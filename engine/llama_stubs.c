/* libllama, as engine/haiku/llama.ml declares it.

   A loaded model is one malloc'd struct holding the model, its context, a
   batch and a sampler, which are made and freed together; its custom block
   holds only the pointer, so a call reads the pointer before it lets go of
   the runtime and nothing it touches then can move. Loading, decoding and
   sampling let go of the runtime: they take from milliseconds to seconds,
   and the program's other threads go on meanwhile. The caller runs one
   call at a time on a model, and never one after unload. */

#define CAML_NAME_SPACE
#include <caml/alloc.h>
#include <caml/custom.h>
#include <caml/memory.h>
#include <caml/mlvalues.h>
#include <caml/threads.h>

#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <llama.h>
#include <stdatomic.h>
#include <stdbool.h>

struct loaded {
  struct llama_model *model;
  struct llama_context *context;
  struct llama_batch_ext *batch;
  struct llama_sampler *sampler;
  const struct llama_vocab *vocab;
  /* Set by boffin_stop, from any thread, and read by llama.cpp as it
     computes, which ends the decode under way at once. */
  atomic_bool stopping;
};

static bool stop_wanted(void *data) {
  return atomic_load(&((struct loaded *)data)->stopping);
}

static void free_loaded(struct loaded *l) {
  if (l == NULL)
    return;
  if (l->sampler != NULL)
    llama_sampler_free(l->sampler);
  if (l->batch != NULL)
    llama_batch_ext_free(l->batch);
  if (l->context != NULL)
    llama_free(l->context);
  if (l->model != NULL)
    llama_model_free(l->model);
  free(l);
}

#define Loaded_ptr(v) (*((struct loaded **)Data_custom_val(v)))

static void finalize_loaded(value v) {
  free_loaded(Loaded_ptr(v));
  Loaded_ptr(v) = NULL;
}

static struct custom_operations loaded_ops = {
    "io.getsente.boffin.loaded", finalize_loaded,
    custom_compare_default,     custom_hash_default,
    custom_serialize_default,   custom_deserialize_default,
    custom_compare_ext_default, custom_fixed_length_default};

/* Only errors reach stderr: llama.cpp otherwise writes pages of its own. */
static void log_errors(enum ggml_log_level level, const char *text,
                       void *user_data) {
  (void)user_data;
  if (level >= GGML_LOG_LEVEL_ERROR)
    fputs(text, stderr);
}

/* Loading reports its progress by printing dots unless told otherwise. */
static bool quiet_progress(float progress, void *user_data) {
  (void)progress;
  (void)user_data;
  return true;
}

value boffin_init(value unit) {
  (void)unit;
  llama_log_set(log_errors, NULL);
  llama_backend_init();
  return Val_unit;
}

value boffin_load(value path, value context_tokens, value threads,
                 value temperature, value seed) {
  CAMLparam5(path, context_tokens, threads, temperature, seed);
  CAMLlocal2(block, some);
  char *file = strdup(String_val(path));
  int n_ctx = Int_val(context_tokens);
  int n_threads = Int_val(threads);
  float temp = (float)Double_val(temperature);
  uint32_t seed_value = (uint32_t)Long_val(seed);
  struct loaded *l = calloc(1, sizeof *l);
  if (file == NULL || l == NULL) {
    free(file);
    free(l);
    CAMLreturn(Val_none);
  }

  caml_release_runtime_system();
  struct llama_model_params model_params = llama_model_default_params();
  model_params.progress_callback = quiet_progress;
  l->model = llama_model_load_from_file(file, model_params);
  if (l->model != NULL) {
    l->vocab = llama_model_get_vocab(l->model);
    struct llama_context_params context_params =
        llama_context_default_params();
    context_params.n_ctx = n_ctx;
    context_params.n_batch = n_ctx;
    context_params.n_threads = n_threads;
    context_params.n_threads_batch = n_threads;
    context_params.abort_callback = stop_wanted;
    context_params.abort_callback_data = l;
    l->context = llama_init_from_model(l->model, context_params);
  }
  if (l->context != NULL)
    l->batch = llama_batch_ext_init(l->context);
  if (l->batch != NULL) {
    l->sampler = llama_sampler_chain_init(llama_sampler_chain_default_params());
    llama_sampler_chain_add(l->sampler, llama_sampler_init_min_p(0.05f, 1));
    llama_sampler_chain_add(l->sampler, llama_sampler_init_temp(temp));
    llama_sampler_chain_add(l->sampler, llama_sampler_init_dist(seed_value));
  }
  caml_acquire_runtime_system();
  free(file);

  if (l->sampler == NULL) {
    free_loaded(l);
    CAMLreturn(Val_none);
  }
  block = caml_alloc_custom(&loaded_ops, sizeof(struct loaded *), 0, 1);
  Loaded_ptr(block) = l;
  some = caml_alloc_some(block);
  CAMLreturn(some);
}

value boffin_unload(value v) {
  finalize_loaded(v);
  return Val_unit;
}

value boffin_format(value v, value roles, value contents) {
  CAMLparam3(v, roles, contents);
  CAMLlocal2(text, some);
  struct loaded *l = Loaded_ptr(v);
  const char *template = llama_model_chat_template(l->model, NULL);
  mlsize_t n = Wosize_val(roles);
  if (template == NULL || n != Wosize_val(contents))
    CAMLreturn(Val_none);

  struct llama_chat_message *chat = calloc(n == 0 ? 1 : n, sizeof *chat);
  if (chat == NULL)
    CAMLreturn(Val_none);
  for (mlsize_t i = 0; i < n; i++) {
    chat[i].role = String_val(Field(roles, i));
    chat[i].content = String_val(Field(contents, i));
  }
  int32_t length = llama_chat_apply_template(template, chat, n, true, NULL, 0);
  char *buffer = length > 0 ? malloc(length) : NULL;
  if (buffer != NULL)
    length =
        llama_chat_apply_template(template, chat, n, true, buffer, length);
  free(chat);
  if (buffer == NULL || length < 0) {
    free(buffer);
    CAMLreturn(Val_none);
  }
  text = caml_alloc_initialized_string(length, buffer);
  free(buffer);
  some = caml_alloc_some(text);
  CAMLreturn(some);
}

value boffin_tokenize(value v, value text) {
  CAMLparam2(v, text);
  CAMLlocal1(tokens);
  struct loaded *l = Loaded_ptr(v);
  int32_t length = caml_string_length(text);
  int32_t n = -llama_tokenize(l->vocab, String_val(text), length, NULL, 0,
                              true, true);
  llama_token *buffer = malloc((n > 0 ? n : 1) * sizeof *buffer);
  if (buffer == NULL || n <= 0 ||
      llama_tokenize(l->vocab, String_val(text), length, buffer, n, true,
                     true) < 0)
    n = 0;
  tokens = n == 0 ? Atom(0) : caml_alloc_tuple(n);
  for (int32_t i = 0; i < n; i++)
    Store_field(tokens, i, Val_int(buffer[i]));
  free(buffer);
  CAMLreturn(tokens);
}

value boffin_context_size(value v) {
  return Val_int(llama_n_ctx(Loaded_ptr(v)->context));
}

value boffin_used(value v) {
  struct loaded *l = Loaded_ptr(v);
  return Val_int(llama_memory_seq_pos_max(llama_get_memory(l->context), 0) +
                 1);
}

value boffin_stop(value v) {
  struct loaded *l = Loaded_ptr(v);
  if (l != NULL)
    atomic_store(&l->stopping, true);
  return Val_unit;
}

value boffin_clear(value v) {
  struct loaded *l = Loaded_ptr(v);
  atomic_store(&l->stopping, false);
  llama_memory_clear(llama_get_memory(l->context), true);
  llama_sampler_reset(l->sampler);
  return Val_unit;
}

/* Decodes the tokens after those already in the context; 0 is success. */
value boffin_decode(value v, value tokens) {
  CAMLparam2(v, tokens);
  struct loaded *l = Loaded_ptr(v);
  mlsize_t n = Wosize_val(tokens);
  if (n == 0)
    CAMLreturn(Val_int(-1));
  llama_token *copy = malloc(n * sizeof *copy);
  if (copy == NULL)
    CAMLreturn(Val_int(-1));
  for (mlsize_t i = 0; i < n; i++)
    copy[i] = Int_val(Field(tokens, i));

  caml_release_runtime_system();
  llama_pos first =
      llama_memory_seq_pos_max(llama_get_memory(l->context), 0) + 1;
  llama_batch_ext_clear(l->batch);
  for (mlsize_t i = 0; i < n; i++) {
    int32_t index = llama_batch_ext_add_token(l->batch, 0, copy[i]);
    llama_pos position = first + (llama_pos)i;
    llama_batch_ext_set_pos(l->batch, index, &position);
  }
  llama_batch_ext_set_output_logits(l->batch, (int32_t)n - 1, true);
  int32_t status = llama_process(l->context, LLAMA_PROCESS_TYPE_DECODE,
                                 l->batch);
  caml_acquire_runtime_system();
  free(copy);
  CAMLreturn(Val_int(status));
}

value boffin_sample(value v) {
  struct loaded *l = Loaded_ptr(v);
  caml_release_runtime_system();
  llama_token token = llama_sampler_sample(l->sampler, l->context, -1);
  caml_acquire_runtime_system();
  return Val_int(token);
}

value boffin_is_end(value v, value token) {
  return Val_bool(llama_vocab_is_eog(Loaded_ptr(v)->vocab, Int_val(token)));
}

value boffin_piece(value v, value token) {
  CAMLparam2(v, token);
  CAMLlocal1(piece);
  struct loaded *l = Loaded_ptr(v);
  char buffer[256];
  int32_t n = llama_token_to_piece(l->vocab, Int_val(token), buffer,
                                   sizeof buffer, 0, false);
  piece = caml_alloc_initialized_string(n > 0 ? n : 0, buffer);
  CAMLreturn(piece);
}
