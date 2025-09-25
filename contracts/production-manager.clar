(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))

(define-map productions
  { production-id: uint }
  {
    title: (string-ascii 100),
    producer: principal,
    status: (string-ascii 20),
    total-budget: uint,
    spent-budget: uint,
    start-date: uint,
    end-date: (optional uint),
    crew-count: uint
  }
)

(define-map crew-assignments
  { production-id: uint, crew-id: uint }
  {
    crew-member: principal,
    role: (string-ascii 50),
    daily-rate: uint,
    start-date: uint,
    end-date: (optional uint),
    status: (string-ascii 20)
  }
)

(define-map equipment-rentals
  { production-id: uint, equipment-id: uint }
  {
    equipment-type: (string-ascii 50),
    rental-cost: uint,
    rental-start: uint,
    rental-end: uint,
    vendor: principal,
    status: (string-ascii 20)
  }
)

(define-map locations
  { production-id: uint, location-id: uint }
  {
    location-name: (string-ascii 100),
    location-cost: uint,
    booking-start: uint,
    booking-end: uint,
    contact: principal,
    status: (string-ascii 20)
  }
)

(define-data-var next-production-id uint u1)
(define-data-var next-crew-id uint u1)
(define-data-var next-equipment-id uint u1)
(define-data-var next-location-id uint u1)

(define-public (create-production
  (title (string-ascii 100))
  (total-budget uint)
  (start-date uint)
)
  (let
    (
      (production-id (var-get next-production-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set productions
      { production-id: production-id }
      {
        title: title,
        producer: tx-sender,
        status: "pre-production",
        total-budget: total-budget,
        spent-budget: u0,
        start-date: start-date,
        end-date: none,
        crew-count: u0
      }
    )
    (var-set next-production-id (+ production-id u1))
    (ok production-id)
  )
)

(define-public (add-crew-member
  (production-id uint)
  (crew-member principal)
  (role (string-ascii 50))
  (daily-rate uint)
  (start-date uint)
)
  (let
    (
      (crew-id (var-get next-crew-id))
      (production (unwrap! (map-get? productions { production-id: production-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set crew-assignments
      { production-id: production-id, crew-id: crew-id }
      {
        crew-member: crew-member,
        role: role,
        daily-rate: daily-rate,
        start-date: start-date,
        end-date: none,
        status: "active"
      }
    )
    (map-set productions
      { production-id: production-id }
      (merge production { crew-count: (+ (get crew-count production) u1) })
    )
    (var-set next-crew-id (+ crew-id u1))
    (ok crew-id)
  )
)

(define-public (rent-equipment
  (production-id uint)
  (equipment-type (string-ascii 50))
  (rental-cost uint)
  (rental-start uint)
  (rental-end uint)
  (vendor principal)
)
  (let
    (
      (equipment-id (var-get next-equipment-id))
      (production (unwrap! (map-get? productions { production-id: production-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set equipment-rentals
      { production-id: production-id, equipment-id: equipment-id }
      {
        equipment-type: equipment-type,
        rental-cost: rental-cost,
        rental-start: rental-start,
        rental-end: rental-end,
        vendor: vendor,
        status: "confirmed"
      }
    )
    (map-set productions
      { production-id: production-id }
      (merge production { spent-budget: (+ (get spent-budget production) rental-cost) })
    )
    (var-set next-equipment-id (+ equipment-id u1))
    (ok equipment-id)
  )
)

(define-public (book-location
  (production-id uint)
  (location-name (string-ascii 100))
  (location-cost uint)
  (booking-start uint)
  (booking-end uint)
  (contact principal)
)
  (let
    (
      (location-id (var-get next-location-id))
      (production (unwrap! (map-get? productions { production-id: production-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set locations
      { production-id: production-id, location-id: location-id }
      {
        location-name: location-name,
        location-cost: location-cost,
        booking-start: booking-start,
        booking-end: booking-end,
        contact: contact,
        status: "booked"
      }
    )
    (map-set productions
      { production-id: production-id }
      (merge production { spent-budget: (+ (get spent-budget production) location-cost) })
    )
    (var-set next-location-id (+ location-id u1))
    (ok location-id)
  )
)

(define-public (update-production-status
  (production-id uint)
  (new-status (string-ascii 20))
)
  (let
    (
      (production (unwrap! (map-get? productions { production-id: production-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set productions
      { production-id: production-id }
      (merge production { status: new-status })
    )
    (ok true)
  )
)

(define-public (wrap-production
  (production-id uint)
  (end-date uint)
)
  (let
    (
      (production (unwrap! (map-get? productions { production-id: production-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set productions
      { production-id: production-id }
      (merge production {
        status: "wrapped",
        end-date: (some end-date)
      })
    )
    (ok true)
  )
)

(define-read-only (get-production (production-id uint))
  (map-get? productions { production-id: production-id })
)

(define-read-only (get-crew-assignment (production-id uint) (crew-id uint))
  (map-get? crew-assignments { production-id: production-id, crew-id: crew-id })
)

(define-read-only (get-equipment-rental (production-id uint) (equipment-id uint))
  (map-get? equipment-rentals { production-id: production-id, equipment-id: equipment-id })
)

(define-read-only (get-location-booking (production-id uint) (location-id uint))
  (map-get? locations { production-id: production-id, location-id: location-id })
)

(define-read-only (get-production-budget-status (production-id uint))
  (match (map-get? productions { production-id: production-id })
    production (ok {
      total-budget: (get total-budget production),
      spent-budget: (get spent-budget production),
      remaining-budget: (- (get total-budget production) (get spent-budget production))
    })
    err-not-found
  )
)

(define-read-only (get-next-production-id)
  (var-get next-production-id)
)


;; title: production-manager
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

