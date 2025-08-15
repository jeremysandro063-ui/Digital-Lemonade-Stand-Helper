;; Digital Lemonade Stand Helper
;; Core business tracking for neighborhood ventures

;; Data structures
(define-map sales
  { stand-id: uint, day: uint }
  {
    cups-sold: uint,
    revenue: uint,
    expenses: uint,
    created-at: uint
  }
)

(define-map customer-feedback
  { stand-id: uint, feedback-id: uint }
  {
    rating: uint,
    comment: (string-ascii 280),
    timestamp: uint
  }
)

(define-map stand-owners
  { stand-id: uint }
  { owner: principal, name: (string-ascii 50) }
)

;; Storage
(define-data-var next-stand-id uint u1)
(define-data-var next-feedback-id uint u1)

;; Error codes
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-RATING u400)

;; Register new lemonade stand
(define-public (register-stand (name (string-ascii 50)))
  (let ((stand-id (var-get next-stand-id)))
    (map-set stand-owners
      { stand-id: stand-id }
      { owner: tx-sender, name: name }
    )
    (var-set next-stand-id (+ stand-id u1))
    (ok stand-id)
  )
)

;; Record daily sales
(define-public (record-sales (stand-id uint) (day uint) (cups-sold uint) (revenue uint) (expenses uint))
  (let ((stand-info (map-get? stand-owners { stand-id: stand-id })))
    (asserts! (is-some stand-info) (err ERR-NOT-FOUND))
    (asserts! (is-eq tx-sender (get owner (unwrap-panic stand-info))) (err ERR-UNAUTHORIZED))

    (map-set sales
      { stand-id: stand-id, day: day }
      {
        cups-sold: cups-sold,
        revenue: revenue,
        expenses: expenses,
        created-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Submit customer feedback
(define-public (submit-feedback (stand-id uint) (rating uint) (comment (string-ascii 280)))
  (let ((feedback-id (var-get next-feedback-id)))
    (asserts! (is-some (map-get? stand-owners { stand-id: stand-id })) (err ERR-NOT-FOUND))
    (asserts! (and (>= rating u1) (<= rating u5)) (err ERR-INVALID-RATING))

    (map-set customer-feedback
      { stand-id: stand-id, feedback-id: feedback-id }
      {
        rating: rating,
        comment: comment,
        timestamp: stacks-block-height
      }
    )
    (var-set next-feedback-id (+ feedback-id u1))
    (ok feedback-id)
  )
)

;; Get sales data
(define-read-only (get-sales (stand-id uint) (day uint))
  (map-get? sales { stand-id: stand-id, day: day })
)

;; Calculate profit for a day
(define-read-only (calculate-profit (stand-id uint) (day uint))
  (match (map-get? sales { stand-id: stand-id, day: day })
    sales-data (ok (- (get revenue sales-data) (get expenses sales-data)))
    (err ERR-NOT-FOUND)
  )
)

;; Get stand info
(define-read-only (get-stand-info (stand-id uint))
  (map-get? stand-owners { stand-id: stand-id })
)

;; Get feedback
(define-read-only (get-feedback (stand-id uint) (feedback-id uint))
  (map-get? customer-feedback { stand-id: stand-id, feedback-id: feedback-id })
)
