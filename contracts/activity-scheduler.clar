;; Summer Camp Activity Scheduler Contract
;; Manages program schedules, activity assignments, and capacity

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-ACTIVITY-NOT-FOUND (err u301))
(define-constant ERR-INVALID-INPUT (err u302))
(define-constant ERR-CAPACITY-FULL (err u303))
(define-constant ERR-AGE-REQUIREMENT (err u304))
(define-constant ERR-PREREQUISITE-NOT-MET (err u305))
(define-constant ERR-TIME-CONFLICT (err u306))

;; Data Variables
(define-data-var next-activity-id uint u1)
(define-data-var next-enrollment-id uint u1)

;; Data Maps
(define-map activities
  { activity-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    instructor: (string-ascii 50),
    location: (string-ascii 50),
    start-time: uint,
    end-time: uint,
    day-of-week: uint,
    capacity: uint,
    enrolled: uint,
    age-min: uint,
    age-max: uint,
    skill-level: (string-ascii 20),
    prerequisites: (string-ascii 100),
    equipment-needed: (string-ascii 100),
    active: bool
  }
)

(define-map activity-enrollments
  { enrollment-id: uint }
  {
    activity-id: uint,
    camper-id: uint,
    enrollment-date: uint,
    status: (string-ascii 20),
    progress-notes: (string-ascii 200),
    completion-status: (string-ascii 20)
  }
)

(define-map camper-enrollments
  { camper-id: uint, activity-id: uint }
  { enrollment-id: uint }
)

(define-map activity-staff
  { staff-principal: principal }
  { role: (string-ascii 30), active: bool, specializations: (string-ascii 100) }
)

(define-map waitlist
  { waitlist-id: uint }
  {
    activity-id: uint,
    camper-id: uint,
    position: uint,
    added-date: uint,
    status: (string-ascii 20)
  }
)

(define-map skill-assessments
  { assessment-id: uint }
  {
    camper-id: uint,
    activity-id: uint,
    skill-level: (string-ascii 20),
    assessment-date: uint,
    assessor: principal,
    notes: (string-ascii 200),
    passed: bool
  }
)

;; Private Functions
(define-private (is-activity-staff (caller principal))
  (or
    (is-eq caller CONTRACT-OWNER)
    (match (map-get? activity-staff { staff-principal: caller })
      staff-info (get active staff-info)
      false
    )
  )
)

(define-private (check-age-requirement (camper-age uint) (activity-id uint))
  (match (map-get? activities { activity-id: activity-id })
    activity-info
      (and
        (>= camper-age (get age-min activity-info))
        (<= camper-age (get age-max activity-info))
      )
    false
  )
)

(define-private (has-capacity (activity-id uint))
  (match (map-get? activities { activity-id: activity-id })
    activity-info (< (get enrolled activity-info) (get capacity activity-info))
    false
  )
)

(define-private (check-time-conflict (camper-id uint) (new-activity-id uint))
  (match (map-get? activities { activity-id: new-activity-id })
    new-activity
      (let
        (
          (new-start (get start-time new-activity))
          (new-end (get end-time new-activity))
          (new-day (get day-of-week new-activity))
        )
        true ;; Simplified - would need to check all camper's activities
      )
    false
  )
)

;; Public Functions

;; Create new activity
(define-public (create-activity
  (name (string-ascii 50))
  (description (string-ascii 200))
  (instructor (string-ascii 50))
  (location (string-ascii 50))
  (start-time uint)
  (end-time uint)
  (day-of-week uint)
  (capacity uint)
  (age-min uint)
  (age-max uint)
  (skill-level (string-ascii 20))
  (prerequisites (string-ascii 100))
  (equipment-needed (string-ascii 100))
)
  (let
    (
      (activity-id (var-get next-activity-id))
    )
    (asserts! (is-activity-staff tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (< start-time end-time) ERR-INVALID-INPUT)
    (asserts! (<= day-of-week u7) ERR-INVALID-INPUT)
    (asserts! (> capacity u0) ERR-INVALID-INPUT)
    (asserts! (<= age-min age-max) ERR-INVALID-INPUT)

    (map-set activities
      { activity-id: activity-id }
      {
        name: name,
        description: description,
        instructor: instructor,
        location: location,
        start-time: start-time,
        end-time: end-time,
        day-of-week: day-of-week,
        capacity: capacity,
        enrolled: u0,
        age-min: age-min,
        age-max: age-max,
        skill-level: skill-level,
        prerequisites: prerequisites,
        equipment-needed: equipment-needed,
        active: true
      }
    )

    (var-set next-activity-id (+ activity-id u1))

    (ok activity-id)
  )
)

;; Enroll camper in activity
(define-public (enroll-camper (activity-id uint) (camper-id uint) (camper-age uint))
  (let
    (
      (enrollment-id (var-get next-enrollment-id))
    )
    (asserts! (is-activity-staff tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (check-age-requirement camper-age activity-id) ERR-AGE-REQUIREMENT)
    (asserts! (has-capacity activity-id) ERR-CAPACITY-FULL)
    (asserts! (check-time-conflict camper-id activity-id) ERR-TIME-CONFLICT)
    (asserts! (is-none (map-get? camper-enrollments { camper-id: camper-id, activity-id: activity-id })) ERR-INVALID-INPUT)

    ;; Create enrollment record
    (map-set activity-enrollments
      { enrollment-id: enrollment-id }
      {
        activity-id: activity-id,
        camper-id: camper-id,
        enrollment-date: block-height,
        status: "enrolled",
        progress-notes: "",
        completion-status: "in-progress"
      }
    )

    ;; Link camper to enrollment
    (map-set camper-enrollments
      { camper-id: camper-id, activity-id: activity-id }
      { enrollment-id: enrollment-id }
    )

    ;; Update activity enrollment count
    (match (map-get? activities { activity-id: activity-id })
      activity-info
        (map-set activities
          { activity-id: activity-id }
          (merge activity-info { enrolled: (+ (get enrolled activity-info) u1) })
        )
      false
    )

    (var-set next-enrollment-id (+ enrollment-id u1))

    (ok enrollment-id)
  )
)

;; Update activity progress
(define-public (update-progress
  (enrollment-id uint)
  (progress-notes (string-ascii 200))
  (completion-status (string-ascii 20))
)
  (match (map-get? activity-enrollments { enrollment-id: enrollment-id })
    enrollment-info
      (begin
        (asserts! (is-activity-staff tx-sender) ERR-NOT-AUTHORIZED)

        (map-set activity-enrollments
          { enrollment-id: enrollment-id }
          (merge enrollment-info {
            progress-notes: progress-notes,
            completion-status: completion-status
          })
        )

        (ok true)
      )
    ERR-ACTIVITY-NOT-FOUND
  )
)

;; Add to waitlist
(define-public (add-to-waitlist (waitlist-id uint) (activity-id uint) (camper-id uint))
  (begin
    (asserts! (is-activity-staff tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (has-capacity activity-id)) ERR-INVALID-INPUT)

    (map-set waitlist
      { waitlist-id: waitlist-id }
      {
        activity-id: activity-id,
        camper-id: camper-id,
        position: u1, ;; Simplified - would calculate actual position
        added-date: block-height,
        status: "waiting"
      }
    )

    (ok waitlist-id)
  )
)

;; Create skill assessment
(define-public (create-skill-assessment
  (assessment-id uint)
  (camper-id uint)
  (activity-id uint)
  (skill-level (string-ascii 20))
  (notes (string-ascii 200))
  (passed bool)
)
  (begin
    (asserts! (is-activity-staff tx-sender) ERR-NOT-AUTHORIZED)

    (map-set skill-assessments
      { assessment-id: assessment-id }
      {
        camper-id: camper-id,
        activity-id: activity-id,
        skill-level: skill-level,
        assessment-date: block-height,
        assessor: tx-sender,
        notes: notes,
        passed: passed
      }
    )

    (ok assessment-id)
  )
)

;; Add activity staff
(define-public (add-activity-staff
  (staff-principal principal)
  (role (string-ascii 30))
  (specializations (string-ascii 100))
)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set activity-staff
      { staff-principal: staff-principal }
      { role: role, active: true, specializations: specializations }
    )

    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-activity (activity-id uint))
  (map-get? activities { activity-id: activity-id })
)

(define-read-only (get-enrollment (enrollment-id uint))
  (map-get? activity-enrollments { enrollment-id: enrollment-id })
)

(define-read-only (get-camper-enrollment (camper-id uint) (activity-id uint))
  (match (map-get? camper-enrollments { camper-id: camper-id, activity-id: activity-id })
    enrollment-ref (map-get? activity-enrollments { enrollment-id: (get enrollment-id enrollment-ref) })
    none
  )
)

(define-read-only (get-waitlist-entry (waitlist-id uint))
  (map-get? waitlist { waitlist-id: waitlist-id })
)

(define-read-only (get-skill-assessment (assessment-id uint))
  (map-get? skill-assessments { assessment-id: assessment-id })
)

(define-read-only (activity-has-capacity (activity-id uint))
  (has-capacity activity-id)
)
