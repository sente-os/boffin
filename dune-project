(lang dune 3.19)
(name boffin)

(implicit_transitive_deps false)

(generate_opam_files true)

(maintainers "Sente")

(authors "Sente")

(license MIT)

(source
 (github sente-os/boffin))

; Boffin's window is written in mlx, OCaml with tags (opam's mlx), which
; ppx_guitype turns into calls on guitype's components.

(dialect
 (name mlx)
 (implementation
  (extension mlx)
  (merlin_reader mlx)
  (format
   (run ocamlformat-mlx --impl %{input-file}))
  (preprocess
   (run mlx-pp %{input-file}))))

(package
 (name boffin)
 (allow_empty)
 (synopsis "The Boffin Kit: a language model on the computer itself, for Haiku and air/OS")
 (depends
  (ocaml
   (>= 5.5))
  (eio
   (>= 1.5))
  (eio_main
   (>= 1.5))
  (guitype
   (and
    (>= 0.6.0)
    (< 0.7.0)))
  (guitype-web
   (and
    (>= 0.6.0)
    (< 0.7.0)))
  (ppx_guitype
   (and
    (>= 0.6.0)
    (< 0.7.0)))
  (mlx
   (>= 0.12))
  (cmarkit
   (>= 0.3.0))
  (digestif
   (>= 1.2.0))
  (ptime
   (>= 1.1.0))
  (boffin-client
   (= :version))
  (mtime
   (>= 2.1.0))
  (alcotest
   (and
    :with-test
    (>= 1.9.1)))
  (qcheck-core
   (and
    :with-test
    (>= 0.25)))
  (qcheck-alcotest
   (and
    :with-test
    (>= 0.25)))
  (ocaml-lsp-server
   (and
    :with-dev-setup
    (>= 1.25.0)))
  (ocamlmerlin-mlx
   (and
    :with-dev-setup
    (>= 0.12)))
  (ocamlformat
   (and
    :with-dev-setup
    (= 0.29.0)))
  (ocamlformat-mlx
   (and
    :with-dev-setup
    (= 0.29.0.1)))
  (hypha-litany
   (and
    :with-dev-setup
    (>= 1.6.0)
    (< 2.0.0)))))

(package
 (name boffin-client)
 (synopsis "How a program asks the Boffin Kit's model, on Haiku and air/OS")
 (depends
  (ocaml
   (>= 5.5))
  (eio
   (>= 1.5))
  (guitype
   (and
    (>= 0.6.0)
    (< 0.7.0)))
  (guitype-web
   (and
    (>= 0.6.0)
    (< 0.7.0)))
  (eio_main
   (and
    :with-test
    (>= 1.5)))
  (alcotest
   (and
    :with-test
    (>= 1.9.1)))))
