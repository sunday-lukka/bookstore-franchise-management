;; title: bookstore_franchise_management
;; version: 1.0.0
;; summary: Smart contract for Bookstore Franchise Management

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INSUFFICIENT-BALANCE u402)
(define-constant CONTRACT-OWNER tx-sender)

(define-map franchises
  { franchise-id: uint }
  { owner: principal, name: (string-ascii 100), location: (string-ascii 100), revenue: uint, created-at: uint, active: bool }
)

(define-map franchise-inventory
  { franchise-id: uint, book-id: uint }
  { title: (string-ascii 100), quantity: uint, price: uint }
)

(define-map franchise-sales
  { franchise-id: uint }
  { total-sales: uint, total-books-sold: uint, last-updated: uint }
)

(define-data-var franchise-counter uint u0)
(define-data-var total-franchises uint u0)

(define-public (register-franchise (name (string-ascii 100)) (location (string-ascii 100)))
  (let ((franchise-id (var-get franchise-counter)))
    (if (map-insert franchises { franchise-id: franchise-id } { owner: tx-sender, name: name, location: location, revenue: u0, created-at: burn-block-height, active: true })
      (begin
        (var-set franchise-counter (+ franchise-id u1))
        (var-set total-franchises (+ (var-get total-franchises) u1))
        (map-insert franchise-sales { franchise-id: franchise-id } { total-sales: u0, total-books-sold: u0, last-updated: burn-block-height })
        (ok franchise-id)
      )
      (err ERR-ALREADY-EXISTS)
    )
  )
)

(define-public (add-inventory (franchise-id uint) (book-id uint) (title (string-ascii 100)) (quantity uint) (price uint))
  (match (map-get? franchises { franchise-id: franchise-id })
    franchise (if (is-eq (get owner franchise) tx-sender)
      (ok (map-set franchise-inventory { franchise-id: franchise-id, book-id: book-id } { title: title, quantity: quantity, price: price }))
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (record-sale (franchise-id uint) (book-id uint) (quantity-sold uint) (sale-amount uint))
  (match (map-get? franchises { franchise-id: franchise-id })
    franchise (if (is-eq (get owner franchise) tx-sender)
      (match (map-get? franchise-inventory { franchise-id: franchise-id, book-id: book-id })
        inventory (if (>= (get quantity inventory) quantity-sold)
          (begin
            (map-set franchise-inventory { franchise-id: franchise-id, book-id: book-id } { title: (get title inventory), quantity: (- (get quantity inventory) quantity-sold), price: (get price inventory) })
            (match (map-get? franchise-sales { franchise-id: franchise-id })
              sales (ok (map-set franchise-sales { franchise-id: franchise-id } { total-sales: (+ (get total-sales sales) sale-amount), total-books-sold: (+ (get total-books-sold sales) quantity-sold), last-updated: burn-block-height }))
              (err ERR-NOT-FOUND)
            )
          )
          (err ERR-INSUFFICIENT-BALANCE)
        )
        (err ERR-NOT-FOUND)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (deactivate-franchise (franchise-id uint))
  (match (map-get? franchises { franchise-id: franchise-id })
    franchise (if (is-eq (get owner franchise) tx-sender)
      (ok (map-set franchises { franchise-id: franchise-id } { owner: (get owner franchise), name: (get name franchise), location: (get location franchise), revenue: (get revenue franchise), created-at: (get created-at franchise), active: false }))
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-franchise (franchise-id uint))
  (map-get? franchises { franchise-id: franchise-id })
)

(define-read-only (get-franchise-sales (franchise-id uint))
  (map-get? franchise-sales { franchise-id: franchise-id })
)

(define-read-only (get-book-inventory (franchise-id uint) (book-id uint))
  (map-get? franchise-inventory { franchise-id: franchise-id, book-id: book-id })
)
