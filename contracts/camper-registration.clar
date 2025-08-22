;; Summer Camp Camper Registration Contract
;; Manages camper enrollment, profiles, and session assignments

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CAMPER-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-REGISTERED (err u102))
(define-constant ERR-INVALID-INPUT (err u103))
(define-constant ERR-SESSION-FULL (err u104))

;; Data Variables
(define-data-var next-camper-id uint u1)
(define-data-var registration-open bool true)

;; Data Maps
(define-map campers
  { camper-id: uint }
  {
    name: (string-ascii 100),
    age: uint,
    guardian-name: (string-ascii 100),
    guardian-phone: (string-ascii 20),
    emergency-contact: (string-ascii 100),
    emergency-phone: (string-ascii 20),
    session-id: uint,
    registration-date: uint,
    status: (string-ascii 20)
  }
)

(define-map camper-by-guardian
  { guardian-principal: principal }
  { camper-id: uint }
)

(define-map sessions
  { session-id: uint }
  {
    name: (string-ascii 50),
    start-date: uint,
    end-date: uint,
    capacity: uint,
    enrolled: uint,
    age-min: uint,
    age-max: uint
  }
)

(define-map staff-permissions
  { staff-principal: principal }
  { role: (string-ascii 20), active: bool }
)

;; Private Functions
(define-private (is-authorized (caller principal))
  (or
    (is-eq caller CONTRACT-OWNER)
    (match (map-get? staff-permissions { staff-principal: caller })
      staff-info (get active staff-info)
      false
    )
  )
)

(define-private (validate-age (age uint))
  (and (>= age u5) (<= age u18))
)

(define-private (session-has-capacity (session-id uint))
  (match (map-get? sessions { session-id: session-id })
    session-info (< (get enrolled session-info) (get capacity session-info))
    false
  )
)

;; Public Functions

;; Register a new camper
(define-public (register-camper
  (name (string-ascii 100))
  (age uint)
  (guardian-name (string-ascii 100))
  (guardian-phone (string-ascii 20))
  (emergency-contact (string-ascii 100))
  (emergency-phone (string-ascii 20))
  (session-id uint)
)
  (let
    (
      (camper-id (var-get next-camper-id))
      (current-block block-height)
    )
    (asserts! (var-get registration-open) ERR-NOT-AUTHORIZED)
    (asserts! (validate-age age) ERR-INVALID-INPUT)
    (asserts! (session-has-capacity session-id) ERR-SESSION-FULL)
    (asserts! (is-none (map-get? camper-by-guardian { guardian-principal: tx-sender })) ERR-ALREADY-REGISTERED)

    ;; Create camper record
    (map-set campers
      { camper-id: camper-id }
      {
        name: name,
        age: age,
        guardian-name: guardian-name,
        guardian-phone: guardian-phone,
        emergency-contact: emergency-contact,
        emergency-phone: emergency-phone,
        session-id: session-id,
        registration-date: current-block,
        status: "registered"
      }
    )

    ;; Link guardian to camper
    (map-set camper-by-guardian
      { guardian-principal: tx-sender }
      { camper-id: camper-id }
    )

    ;; Update session enrollment
    (match (map-get? sessions { session-id: session-id })
      session-info
        (map-set sessions
          { session-id: session-id }
          (merge session-info { enrolled: (+ (get enrolled session-info) u1) })
        )
      false
    )

    ;; Increment camper ID
    (var-set next-camper-id (+ camper-id u1))

    (ok camper-id)
  )
)

;; Create a new session
(define-public (create-session
  (session-id uint)
  (name (string-ascii 50))
  (start-date uint)
  (end-date uint)
  (capacity uint)
  (age-min uint)
  (age-max uint)
)
  (begin
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (< start-date end-date) ERR-INVALID-INPUT)
    (asserts! (> capacity u0) ERR-INVALID-INPUT)
    (asserts! (<= age-min age-max) ERR-INVALID-INPUT)

    (map-set sessions
      { session-id: session-id }
      {
        name: name,
        start-date: start-date,
        end-date: end-date,
        capacity: capacity,
        enrolled: u0,
        age-min: age-min,
        age-max: age-max
      }
    )

    (ok session-id)
  )
)

;; Update camper status
(define-public (update-camper-status (camper-id uint) (new-status (string-ascii 20)))
  (begin
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)

    (match (map-get? campers { camper-id: camper-id })
      camper-info
        (begin
          (map-set campers
            { camper-id: camper-id }
            (merge camper-info { status: new-status })
          )
          (ok true)
        )
      ERR-CAMPER-NOT-FOUND
    )
  )
)

;; Add staff member
(define-public (add-staff (staff-principal principal) (role (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set staff-permissions
      { staff-principal: staff-principal }
      { role: role, active: true }
    )

    (ok true)
  )
)

;; Toggle registration status
(define-public (toggle-registration)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set registration-open (not (var-get registration-open)))
    (ok (var-get registration-open))
  )
)

;; Read-only functions

(define-read-only (get-camper (camper-id uint))
  (map-get? campers { camper-id: camper-id })
)

(define-read-only (get-camper-by-guardian (guardian-principal principal))
  (match (map-get? camper-by-guardian { guardian-principal: guardian-principal })
    guardian-info (map-get? campers { camper-id: (get camper-id guardian-info) })
    none
  )
)

(define-read-only (get-session (session-id uint))
  (map-get? sessions { session-id: session-id })
)

(define-read-only (is-registration-open)
  (var-get registration-open)
)

(define-read-only (get-next-camper-id)
  (var-get next-camper-id)
)
