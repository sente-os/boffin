(lang dune 3.19)
(name brain)

(implicit_transitive_deps false)

(generate_opam_files true)

(maintainers "Sente")

(authors "Sente")

(license MIT)

(source
 (github sente-os/brain))

(package
 (name brain)
 (allow_empty)
 (synopsis "The Brain Kit: a language model on the computer itself, for Haiku and air/OS")
 (depends
  (ocaml
   (>= 5.5))
  (eio
   (>= 1.5))
  (eio_main
   (>= 1.5))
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
  (ocamlformat
   (and
    :with-dev-setup
    (= 0.29.0)))
  (hypha-litany
   (and
    :with-dev-setup
    (>= 1.6.0)
    (< 2.0.0)))))
