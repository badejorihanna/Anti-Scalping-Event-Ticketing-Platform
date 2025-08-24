;; Anti-Scalping Event Ticketing Platform - Event Management Contract
;; This contract manages event creation, capacity, and revenue sharing

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-EVENT-NOT-FOUND (err u201))
(define-constant ERR-EVENT-ALREADY-EXISTS (err u202))
(define-constant ERR-INVALID-CAPACITY (err u203))
(define-constant ERR-INVALID-REVENUE-SPLIT (err u204))
(define-constant ERR-EVENT-NOT-ACTIVE (err u205))
(define-constant ERR-EVENT-ENDED (err u206))
(define-constant ERR-CAPACITY-EXCEEDED (err u207))
(define-constant ERR-INVALID-DATE (err u208))
(define-constant ERR-INVALID-PRICE (err u209))
(define-constant ERR-SEATS-ALREADY-ALLOCATED (err u210))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Event status constants
(define-constant EVENT-STATUS-CREATED u1)
(define-constant EVENT-STATUS-ACTIVE u2)
(define-constant EVENT-STATUS-ENDED u3)
(define-constant EVENT-STATUS-CANCELLED u4)

;; Data structures
(define-map events
  { event-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 500),
    venue: (string-ascii 100),
    organizer: principal,
    artist: principal,
    venue-owner: principal,
    event-date: uint,
    total-capacity: uint,
    tickets-sold: uint,
    base-price: uint,
    status: uint,
    created-at: uint,
    revenue-splits: {
      artist-percentage: uint,
      venue-percentage: uint,
      organizer-percentage: uint
    }
  }
)

(define-map event-seats
  { event-id: uint, section: (string-ascii 20) }
  {
    total-seats: uint,
    available-seats: uint,
    price-multiplier: uint,
    seat-rows: (list 50 (string-ascii 10))
  }
)

(define-map seat-allocation
  { event-id: uint, section: (string-ascii 20), row: (string-ascii 10), seat-number: uint }
  {
    allocated: bool,
    ticket-id: (optional uint),
    allocated-to: (optional principal)
  }
)

(define-map organizer-permissions
  { organizer: principal }
  { authorized: bool }
)

;; Event counter for unique IDs
(define-data-var next-event-id uint u1)

;; Authorization functions
(define-public (authorize-organizer (organizer principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set organizer-permissions { organizer: organizer } { authorized: true }))
  )
)

(define-public (revoke-organizer-authorization (organizer principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set organizer-permissions { organizer: organizer } { authorized: false }))
  )
)

(define-read-only (is-authorized-organizer (organizer principal))
  (default-to false (get authorized (map-get? organizer-permissions { organizer: organizer })))
)

;; Event creation and management
(define-public (create-event
  (name (string-ascii 100))
  (description (string-ascii 500))
  (venue (string-ascii 100))
  (artist principal)
  (venue-owner principal)
  (event-date uint)
  (total-capacity uint)
  (base-price uint)
  (artist-percentage uint)
  (venue-percentage uint)
  (organizer-percentage uint)
)
  (let
    (
      (event-id (var-get next-event-id))
    )
    ;; Only authorized organizers can create events
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized-organizer tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (> total-capacity u0) ERR-INVALID-CAPACITY)
    (asserts! (> event-date block-height) ERR-INVALID-DATE)
    (asserts! (> base-price u0) ERR-INVALID-PRICE)
    (asserts! (is-eq (+ artist-percentage venue-percentage organizer-percentage) u100) ERR-INVALID-REVENUE-SPLIT)

    ;; Create the event
    (map-set events
      { event-id: event-id }
      {
        name: name,
        description: description,
        venue: venue,
        organizer: tx-sender,
        artist: artist,
        venue-owner: venue-owner,
        event-date: event-date,
        total-capacity: total-capacity,
        tickets-sold: u0,
        base-price: base-price,
        status: EVENT-STATUS-CREATED,
        created-at: block-height,
        revenue-splits: {
          artist-percentage: artist-percentage,
          venue-percentage: venue-percentage,
          organizer-percentage: organizer-percentage
        }
      }
    )

    ;; Increment event counter
    (var-set next-event-id (+ event-id u1))

    (ok event-id)
  )
)

(define-public (add-seating-section
  (event-id uint)
  (section (string-ascii 20))
  (total-seats uint)
  (price-multiplier uint)
  (seat-rows (list 50 (string-ascii 10)))
)
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) ERR-EVENT-NOT-FOUND))
    )
    ;; Only event organizer can add seating sections
    (asserts! (is-eq tx-sender (get organizer event-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status event-data) EVENT-STATUS-CREATED) ERR-EVENT-NOT-ACTIVE)
    (asserts! (> total-seats u0) ERR-INVALID-CAPACITY)

    ;; Add seating section
    (map-set event-seats
      { event-id: event-id, section: section }
      {
        total-seats: total-seats,
        available-seats: total-seats,
        price-multiplier: price-multiplier,
        seat-rows: seat-rows
      }
    )

    (ok true)
  )
)

(define-public (activate-event (event-id uint))
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) ERR-EVENT-NOT-FOUND))
    )
    ;; Only event organizer can activate events
    (asserts! (is-eq tx-sender (get organizer event-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status event-data) EVENT-STATUS-CREATED) ERR-EVENT-NOT-ACTIVE)

    ;; Activate the event
    (map-set events
      { event-id: event-id }
      (merge event-data { status: EVENT-STATUS-ACTIVE })
    )

    (ok true)
  )
)

(define-public (end-event (event-id uint))
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) ERR-EVENT-NOT-FOUND))
    )
    ;; Only event organizer can end events
    (asserts! (is-eq tx-sender (get organizer event-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status event-data) EVENT-STATUS-ACTIVE) ERR-EVENT-NOT-ACTIVE)

    ;; End the event
    (map-set events
      { event-id: event-id }
      (merge event-data { status: EVENT-STATUS-ENDED })
    )

    (ok true)
  )
)

(define-public (cancel-event (event-id uint))
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) ERR-EVENT-NOT-FOUND))
    )
    ;; Only event organizer can cancel events
    (asserts! (is-eq tx-sender (get organizer event-data)) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq (get status event-data) EVENT-STATUS-ENDED)) ERR-EVENT-ENDED)

    ;; Cancel the event
    (map-set events
      { event-id: event-id }
      (merge event-data { status: EVENT-STATUS-CANCELLED })
    )

    (ok true)
  )
)

;; Seat allocation functions
(define-public (allocate-seat
  (event-id uint)
  (section (string-ascii 20))
  (row (string-ascii 10))
  (seat-number uint)
  (buyer principal)
  (ticket-id uint)
)
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) ERR-EVENT-NOT-FOUND))
      (section-data (unwrap! (map-get? event-seats { event-id: event-id, section: section }) ERR-EVENT-NOT-FOUND))
      (seat-key { event-id: event-id, section: section, row: row, seat-number: seat-number })
      (existing-allocation (map-get? seat-allocation seat-key))
    )
    ;; Only authorized contracts can allocate seats
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender (get organizer event-data))) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status event-data) EVENT-STATUS-ACTIVE) ERR-EVENT-NOT-ACTIVE)
    (asserts! (is-none existing-allocation) ERR-SEATS-ALREADY-ALLOCATED)
    (asserts! (> (get available-seats section-data) u0) ERR-CAPACITY-EXCEEDED)

    ;; Allocate the seat
    (map-set seat-allocation
      seat-key
      {
        allocated: true,
        ticket-id: (some ticket-id),
        allocated-to: (some buyer)
      }
    )

    ;; Update available seats
    (map-set event-seats
      { event-id: event-id, section: section }
      (merge section-data { available-seats: (- (get available-seats section-data) u1) })
    )

    ;; Update tickets sold
    (map-set events
      { event-id: event-id }
      (merge event-data { tickets-sold: (+ (get tickets-sold event-data) u1) })
    )

    (ok true)
  )
)

(define-public (deallocate-seat
  (event-id uint)
  (section (string-ascii 20))
  (row (string-ascii 10))
  (seat-number uint)
)
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) ERR-EVENT-NOT-FOUND))
      (section-data (unwrap! (map-get? event-seats { event-id: event-id, section: section }) ERR-EVENT-NOT-FOUND))
      (seat-key { event-id: event-id, section: section, row: row, seat-number: seat-number })
    )
    ;; Only event organizer can deallocate seats
    (asserts! (is-eq tx-sender (get organizer event-data)) ERR-NOT-AUTHORIZED)

    ;; Deallocate the seat
    (map-delete seat-allocation seat-key)

    ;; Update available seats
    (map-set event-seats
      { event-id: event-id, section: section }
      (merge section-data { available-seats: (+ (get available-seats section-data) u1) })
    )

    ;; Update tickets sold
    (map-set events
      { event-id: event-id }
      (merge event-data { tickets-sold: (- (get tickets-sold event-data) u1) })
    )

    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-event-info (event-id uint))
  (map-get? events { event-id: event-id })
)

(define-read-only (get-event-seating (event-id uint) (section (string-ascii 20)))
  (map-get? event-seats { event-id: event-id, section: section })
)

(define-read-only (get-seat-allocation (event-id uint) (section (string-ascii 20)) (row (string-ascii 10)) (seat-number uint))
  (map-get? seat-allocation { event-id: event-id, section: section, row: row, seat-number: seat-number })
)

(define-read-only (is-seat-available (event-id uint) (section (string-ascii 20)) (row (string-ascii 10)) (seat-number uint))
  (is-none (map-get? seat-allocation { event-id: event-id, section: section, row: row, seat-number: seat-number }))
)

(define-read-only (get-event-capacity (event-id uint))
  (match (map-get? events { event-id: event-id })
    event-data (some (get total-capacity event-data))
    none
  )
)

(define-read-only (get-tickets-sold (event-id uint))
  (match (map-get? events { event-id: event-id })
    event-data (some (get tickets-sold event-data))
    none
  )
)

(define-read-only (get-available-capacity (event-id uint))
  (match (map-get? events { event-id: event-id })
    event-data (some (- (get total-capacity event-data) (get tickets-sold event-data)))
    none
  )
)

(define-read-only (get-event-status (event-id uint))
  (match (map-get? events { event-id: event-id })
    event-data (some (get status event-data))
    none
  )
)

(define-read-only (get-event-revenue-splits (event-id uint))
  (match (map-get? events { event-id: event-id })
    event-data (some (get revenue-splits event-data))
    none
  )
)

(define-read-only (get-event-organizer (event-id uint))
  (match (map-get? events { event-id: event-id })
    event-data (some (get organizer event-data))
    none
  )
)

(define-read-only (get-next-event-id)
  (var-get next-event-id)
)

(define-read-only (is-event-active (event-id uint))
  (match (map-get? events { event-id: event-id })
    event-data (is-eq (get status event-data) EVENT-STATUS-ACTIVE)
    false
  )
)

;; Contract metadata
(define-read-only (get-contract-info)
  {
    name: "Anti-Scalping Event Manager",
    version: "1.0.0",
    description: "Event creation and management with capacity control and revenue sharing"
  }
)
