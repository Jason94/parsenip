(defpackage :parsenip/tests/core
  (:use #:coalton #:coalton-prelude #:coalton-testing
   #:parsenip
   #:parsenip/sources
   #:parsenip/tests/utils
   )
  (:import-from #:coalton/result
   #:err?))
(in-package :parsenip/tests/core)

(named-readtables:in-readtable coalton:coalton)

(fiasco:define-test-package #:parsenip/tests/core-fiasco)
(coalton-fiasco-init #:parsenip/tests/core-fiasco)

(define-test test-commit-locks-alt-branch-and-cursor ()
  (let result = (parse-source "foo"
                              (partial (alt (do
                                             (next-token #\f)
                                             (commit
                                              (next-token #\a)))
                                            (do
                                             (literal (#\f #\o #\o) Unit)
                                             (eof)
                                             (pure #\z))))))
  (is (== (Some 1)
          (err-cursor result))))

(define-test test-eof-matches-and-doesnt-advance ()
  (let result = (parse-source ""
                              (partial (eof))))
  (is (== (Ok (Tuple 0 Unit))
          result)))

(define-test test-eof-fails-before-eof ()
  (let result = (parse-source " "
                              (partial (eof))))
  (is (err? result)))

(define-test test-flatten-opt-succeedes-doesnt-advance ()
  (let result = (parse-source " "
                              (partial (flatten-opt (pure (Some Unit))))))
  (is (== (Ok (Tuple 0 Unit))
          result)))

(define-test test-flatten-opt-fails ()
  (let result = (parse-source " "
                              (partial (flatten-opt (pure None)))))
  (is (err? result)))

(define-test test-look-ahead-succeedes-doesnt-advance ()
  (let result = (parse-source "a"
                              (partial (look-ahead (next)))))
  (is (== (Ok (Tuple 0 #\a))
          result)))

(define-test test-peek-matches-and-doesnt-advance ()
  (let result = (parse-source "a"
                              (partial (peek))))
  (is (== (Ok (Tuple 0 #\a))
          result)))

(define-test test-peek-fails-at-eof ()
  (let result = (parse-source ""
                              (partial (peek))))
  (is (err? result)))

(define-test test-peek-backtracks-on-fail ()
  (let result = (parse-source ""
                              (partial (alt (peek)
                                            (pure #\z)))))
  (is (== (Ok (Tuple 0 #\z))
          result)))

(define-test test-next-matches-and-advances ()
  (let result = (parse-source "a"
                              (partial (next))))
  (is (== (Ok (Tuple 1 #\a))
          result)))

(define-test test-next-fails-at-eof ()
  (let result = (parse-source ""
                              (partial (next))))
  (is (err? result)))

(define-test test-next-backtracks-on-fail ()
  (let result = (parse-source ""
                              (partial (alt (next)
                                            (pure #\z)))))
  (is (== (Ok (Tuple 0 #\z))
          result)))

(define-test test-many-till-p-fail-at-0-backtracks ()
  (let result = (parse-source "bbb"
                              (many-till (next-token #\a)
                                         (next-token #\z))))
  (let _ = (the (ParseResult UFix (Vector Char)) result))
  (is (== (Some 0)
          (err-cursor result))))

(define-test test-many-till-end-succeed-end-advances-cursor ()
  (let result = (parse-source "aab"
                              (partial (many-till (next-token #\a)
                                                  (next-token #\b)))))
  (let _ = (the (ParseResult UFix (Tuple UFix (Vector Char))) result))
  (is (== (Some 3)
          (partial-suc-cursor result)))
  (is (== (Some [#\a #\a])
          (partial-suc-value result))))

(define-test test-count-fail-backtracks ()
  (let result = (parse-source "0aacb"
                              (do
                               (next)
                               (count 3 (next-token #\a)))))
  (let _ = (the (ParseResult UFix (Vector Char)) result))
  (is (== (Some 1)
          (err-cursor result))))

(define-test test-literal-success ()
  (let result = (parse-source "foobar"
                              (partial (literal (#\f #\o #\o) 1))))
  (is (== (Some 3)
          (partial-suc-cursor result)))
  (is (== (Some 1)
          (partial-suc-value result))))

(define-test test-literal-backtracks-on-mismatch ()
  (let result = (parse-source "fozbar"
                              (partial (literal (#\f #\o #\o) 1))))
  (is (== (Some 0)
          (err-cursor result))))

(define-test test-literal-backtracks-on-fail ()
  (let result = (parse-source "fo"
                              (partial (literal (#\f #\o #\o) 1))))
  (is (== (Some 0)
          (err-cursor result))))

(define-test test-switch-success ()
  (let result = (parse-source
                 "foobar"
                 (partial
                  (switch
                      (((#\a #\b)     "100")
                       ((#\f #\o #\z) "200")
                       ((#\f #\o #\o) "300")
                       ((#\f #\g #\h) "400"))))))
  (is (== (Some 3)
          (partial-suc-cursor result)))
  (is (== (Some "300")
          (partial-suc-value result))))

(define-test test-switch-failure ()
  (let result = (parse-source
                 "farfoo"
                 (partial
                  (switch
                      (((#\a #\b)     "100")
                       ((#\f #\o #\z) "200")
                       ((#\f #\o #\o) "300")
                       ((#\f #\g #\h) "400"))))))
  (is (== (Some 0)
          (err-cursor result))))

(define-test test-switchM-success ()
  (let result = (parse-source
                 "foobar"
                 (partial
                  (switchM
                      (((#\a #\b)     (pure "100"))
                       ((#\f #\o #\z) (pure "200"))
                       ((#\f #\o #\o) (pure "300"))
                       ((#\f #\g #\h) (pure "400")))))))
  (is (== (Some 3)
          (partial-suc-cursor result)))
  (is (== (Some "300")
          (partial-suc-value result))))

(define-test test-switchM-failure ()
  (let result = (parse-source
                 "farfoo"
                 (partial
                  (switchM
                      (((#\a #\b)     (pure "100"))
                       ((#\f #\o #\z) (pure "200"))
                       ((#\f #\o #\o) (pure "300"))
                       ((#\f #\g #\h) (pure "400")))))))
  (is (== (Some 0)
          (err-cursor result))))
