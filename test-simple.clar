(define-constant CONTRACT_OWNER tx-sender)
(define-data-var platform-fee-rate uint u250)

(define-public (set-platform-fee-rate (new-rate uint))
  (asserts! (is-eq tx-sender CONTRACT_OWNER) (err u100))
  (asserts! (<= new-rate u1000) (err u102))
  (ok (var-set platform-fee-rate new-rate))
)
