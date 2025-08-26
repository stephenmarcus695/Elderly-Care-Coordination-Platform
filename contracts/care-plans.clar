;; Care Plans Management Contract
;; Manages comprehensive care plans for elderly individuals

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-PLAN-NOT-FOUND (err u404))
(define-constant ERR-INVALID-INPUT (err u400))
(define-constant ERR-ALREADY-EXISTS (err u409))

;; Data Variables
(define-data-var next-plan-id uint u1)

;; Data Maps
(define-map care-plans
  { plan-id: uint }
  {
    patient-id: principal,
    caregiver-id: principal,
    plan-type: (string-ascii 50),
    medical-conditions: (string-ascii 500),
    medications: (string-ascii 500),
    dietary-restrictions: (string-ascii 300),
    mobility-level: uint,
    cognitive-status: uint,
    emergency-procedures: (string-ascii 500),
    created-at: uint,
    updated-at: uint,
    is-active: bool
  }
)

(define-map patient-plans
  { patient-id: principal }
  { plan-ids: (list 10 uint) }
)

(define-map caregiver-assignments
  { caregiver-id: principal }
  { assigned-plans: (list 20 uint) }
)

(define-map authorized-users
  { user: principal }
  { role: (string-ascii 20) }
)

;; Private Functions
(define-private (is-authorized (user principal))
  (or
    (is-eq user CONTRACT-OWNER)
    (is-some (map-get? authorized-users { user: user }))
  )
)

(define-private (validate-mobility-level (level uint))
  (and (>= level u1) (<= level u5))
)

(define-private (validate-cognitive-status (status uint))
  (and (>= status u1) (<= status u5))
)

;; Public Functions
(define-public (add-authorized-user (user principal) (role (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-users { user: user } { role: role }))
  )
)

(define-public (create-care-plan
  (patient-id principal)
  (caregiver-id principal)
  (plan-type (string-ascii 50))
  (medical-conditions (string-ascii 500))
  (medications (string-ascii 500))
  (dietary-restrictions (string-ascii 300))
  (mobility-level uint)
  (cognitive-status uint)
  (emergency-procedures (string-ascii 500))
)
  (let
    (
      (plan-id (var-get next-plan-id))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (validate-mobility-level mobility-level) ERR-INVALID-INPUT)
    (asserts! (validate-cognitive-status cognitive-status) ERR-INVALID-INPUT)

    (map-set care-plans
      { plan-id: plan-id }
      {
        patient-id: patient-id,
        caregiver-id: caregiver-id,
        plan-type: plan-type,
        medical-conditions: medical-conditions,
        medications: medications,
        dietary-restrictions: dietary-restrictions,
        mobility-level: mobility-level,
        cognitive-status: cognitive-status,
        emergency-procedures: emergency-procedures,
        created-at: current-time,
        updated-at: current-time,
        is-active: true
      }
    )

    (let
      (
        (existing-plans (default-to (list) (get plan-ids (map-get? patient-plans { patient-id: patient-id }))))
      )
      (map-set patient-plans
        { patient-id: patient-id }
        { plan-ids: (unwrap-panic (as-max-len? (append existing-plans plan-id) u10)) }
      )
    )

    (let
      (
        (existing-assignments (default-to (list) (get assigned-plans (map-get? caregiver-assignments { caregiver-id: caregiver-id }))))
      )
      (map-set caregiver-assignments
        { caregiver-id: caregiver-id }
        { assigned-plans: (unwrap-panic (as-max-len? (append existing-assignments plan-id) u20)) }
      )
    )

    (var-set next-plan-id (+ plan-id u1))
    (ok plan-id)
  )
)

(define-public (update-care-plan
  (plan-id uint)
  (medical-conditions (string-ascii 500))
  (medications (string-ascii 500))
  (dietary-restrictions (string-ascii 300))
  (mobility-level uint)
  (cognitive-status uint)
  (emergency-procedures (string-ascii 500))
)
  (let
    (
      (existing-plan (unwrap! (map-get? care-plans { plan-id: plan-id }) ERR-PLAN-NOT-FOUND))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (validate-mobility-level mobility-level) ERR-INVALID-INPUT)
    (asserts! (validate-cognitive-status cognitive-status) ERR-INVALID-INPUT)

    (ok (map-set care-plans
      { plan-id: plan-id }
      (merge existing-plan {
        medical-conditions: medical-conditions,
        medications: medications,
        dietary-restrictions: dietary-restrictions,
        mobility-level: mobility-level,
        cognitive-status: cognitive-status,
        emergency-procedures: emergency-procedures,
        updated-at: current-time
      })
    ))
  )
)

(define-public (deactivate-care-plan (plan-id uint))
  (let
    (
      (existing-plan (unwrap! (map-get? care-plans { plan-id: plan-id }) ERR-PLAN-NOT-FOUND))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)

    (ok (map-set care-plans
      { plan-id: plan-id }
      (merge existing-plan {
        is-active: false,
        updated-at: current-time
      })
    ))
  )
)

;; Read-only functions
(define-read-only (get-care-plan (plan-id uint))
  (map-get? care-plans { plan-id: plan-id })
)

(define-read-only (get-patient-plans (patient-id principal))
  (map-get? patient-plans { patient-id: patient-id })
)

(define-read-only (get-caregiver-assignments (caregiver-id principal))
  (map-get? caregiver-assignments { caregiver-id: caregiver-id })
)

(define-read-only (get-next-plan-id)
  (var-get next-plan-id)
)
