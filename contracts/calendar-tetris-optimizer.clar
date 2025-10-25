;; Calendar Tetris Optimizer Contract
;; Finds optimal 'conflicting appointment' excuses from your actual schedule

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-time (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-no-conflict (err u205))
(define-constant err-invalid-duration (err u206))

;; Excuse templates
(define-constant excuse-type-client-meeting u1)
(define-constant excuse-type-team-sync u2)
(define-constant excuse-type-training u3)
(define-constant excuse-type-one-on-one u4)
(define-constant excuse-type-vendor-call u5)
(define-constant excuse-type-quarterly-review u6)

;; Data Variables
(define-data-var total-appointments uint u0)
(define-data-var total-conflicts-found uint u0)
(define-data-var total-excuses-generated uint u0)

;; Data Maps
(define-map appointments
  { appointment-id: uint }
  {
    owner: principal,
    start-time: uint,
    end-time: uint,
    duration: uint,
    title: (string-ascii 100),
    excuse-type: uint,
    is-available-for-excuse: bool,
    times-used: uint,
    created-at: uint
  }
)

(define-map user-appointments
  { user: principal, index: uint }
  { appointment-id: uint }
)

(define-map user-appointment-count
  { user: principal }
  { count: uint }
)

(define-map excuse-history
  { excuse-id: uint }
  {
    user: principal,
    appointment-id: uint,
    generated-at: uint,
    target-start-time: uint,
    target-end-time: uint,
    excuse-message: (string-ascii 200)
  }
)

(define-map user-statistics
  { user: principal }
  {
    total-appointments: uint,
    total-excuses-used: uint,
    most-used-excuse-type: uint
  }
)

;; Private Functions

(define-private (check-time-overlap (start1 uint) (end1 uint) (start2 uint) (end2 uint))
  (and (< start1 end2) (< start2 end1))
)

(define-private (get-excuse-message (excuse-type uint) (title (string-ascii 100)))
  (if (is-eq excuse-type excuse-type-client-meeting)
    "Critical client meeting scheduled"
    (if (is-eq excuse-type excuse-type-team-sync)
      "Essential team synchronization"
      (if (is-eq excuse-type excuse-type-training)
        "Mandatory training session"
        (if (is-eq excuse-type excuse-type-one-on-one)
          "Prior commitment with leadership"
          (if (is-eq excuse-type excuse-type-vendor-call)
            "Vendor coordination call"
            "Quarterly performance review"
          )
        )
      )
    )
  )
)

(define-private (update-user-stats (user principal) (excuse-type uint))
  (let
    (
      (current-stats (default-to
        { total-appointments: u0, total-excuses-used: u0, most-used-excuse-type: u1 }
        (map-get? user-statistics { user: user })
      ))
    )
    (map-set user-statistics
      { user: user }
      {
        total-appointments: (get total-appointments current-stats),
        total-excuses-used: (+ (get total-excuses-used current-stats) u1),
        most-used-excuse-type: excuse-type
      }
    )
    true
  )
)

(define-private (increment-appointment-usage (appointment-id uint))
  (match (map-get? appointments { appointment-id: appointment-id })
    appointment
      (begin
        (map-set appointments
          { appointment-id: appointment-id }
          (merge appointment { times-used: (+ (get times-used appointment) u1) })
        )
        true
      )
    false
  )
)

;; Public Functions

(define-public (register-appointment
  (start-time uint)
  (end-time uint)
  (title (string-ascii 100))
  (excuse-type uint)
  (is-available-for-excuse bool)
)
  (let
    (
      (appointment-id (+ (var-get total-appointments) u1))
      (duration (- end-time start-time))
      (user-count (default-to u0 (get count (map-get? user-appointment-count { user: tx-sender }))))
    )
    (asserts! (< start-time end-time) err-invalid-time)
    (asserts! (> duration u0) err-invalid-duration)
    (asserts! (<= excuse-type excuse-type-quarterly-review) err-invalid-time)
    (asserts! (>= excuse-type excuse-type-client-meeting) err-invalid-time)
    
    (map-set appointments
      { appointment-id: appointment-id }
      {
        owner: tx-sender,
        start-time: start-time,
        end-time: end-time,
        duration: duration,
        title: title,
        excuse-type: excuse-type,
        is-available-for-excuse: is-available-for-excuse,
        times-used: u0,
        created-at: stacks-block-height
      }
    )
    
    (map-set user-appointments
      { user: tx-sender, index: user-count }
      { appointment-id: appointment-id }
    )
    
    (map-set user-appointment-count
      { user: tx-sender }
      { count: (+ user-count u1) }
    )
    
    (var-set total-appointments appointment-id)
    
    (ok appointment-id)
  )
)

(define-public (find-conflict (target-start uint) (target-end uint))
  (let
    (
      (user-count (default-to u0 (get count (map-get? user-appointment-count { user: tx-sender }))))
    )
    (asserts! (< target-start target-end) err-invalid-time)
    (asserts! (> user-count u0) err-no-conflict)
    
    ;; For simplicity, we'll check the first available appointment
    ;; In a real implementation, you'd iterate through all appointments
    (match (map-get? user-appointments { user: tx-sender, index: u0 })
      user-apt
        (match (map-get? appointments { appointment-id: (get appointment-id user-apt) })
          apt
            (if (and 
                  (get is-available-for-excuse apt)
                  (check-time-overlap (get start-time apt) (get end-time apt) target-start target-end)
                )
              (begin
                (var-set total-conflicts-found (+ (var-get total-conflicts-found) u1))
                (ok (get appointment-id user-apt))
              )
              err-no-conflict
            )
          err-not-found
        )
      err-not-found
    )
  )
)

(define-public (generate-excuse (appointment-id uint) (target-start uint) (target-end uint))
  (let
    (
      (appointment (unwrap! (map-get? appointments { appointment-id: appointment-id }) err-not-found))
      (excuse-id (+ (var-get total-excuses-generated) u1))
      (excuse-msg (get-excuse-message (get excuse-type appointment) (get title appointment)))
    )
    (asserts! (is-eq tx-sender (get owner appointment)) err-unauthorized)
    (asserts! (get is-available-for-excuse appointment) err-no-conflict)
    (asserts! (< target-start target-end) err-invalid-time)
    
    (map-set excuse-history
      { excuse-id: excuse-id }
      {
        user: tx-sender,
        appointment-id: appointment-id,
        generated-at: stacks-block-height,
        target-start-time: target-start,
        target-end-time: target-end,
        excuse-message: excuse-msg
      }
    )
    
    (increment-appointment-usage appointment-id)
    (update-user-stats tx-sender (get excuse-type appointment))
    (var-set total-excuses-generated excuse-id)
    
    (ok { excuse-id: excuse-id, message: excuse-msg })
  )
)

(define-public (update-appointment-availability (appointment-id uint) (is-available bool))
  (let
    (
      (appointment (unwrap! (map-get? appointments { appointment-id: appointment-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner appointment)) err-unauthorized)
    (map-set appointments
      { appointment-id: appointment-id }
      (merge appointment { is-available-for-excuse: is-available })
    )
    (ok true)
  )
)

(define-public (delete-appointment (appointment-id uint))
  (let
    (
      (appointment (unwrap! (map-get? appointments { appointment-id: appointment-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner appointment)) err-unauthorized)
    (map-delete appointments { appointment-id: appointment-id })
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-appointment (appointment-id uint))
  (ok (map-get? appointments { appointment-id: appointment-id }))
)

(define-read-only (get-user-appointment-count (user principal))
  (ok (default-to u0 (get count (map-get? user-appointment-count { user: user }))))
)

(define-read-only (get-user-appointment-by-index (user principal) (index uint))
  (match (map-get? user-appointments { user: user, index: index })
    user-apt (ok (map-get? appointments { appointment-id: (get appointment-id user-apt) }))
    (ok none)
  )
)

(define-read-only (get-excuse-history (excuse-id uint))
  (ok (map-get? excuse-history { excuse-id: excuse-id }))
)

(define-read-only (get-user-statistics (user principal))
  (ok (map-get? user-statistics { user: user }))
)

(define-read-only (get-total-appointments)
  (ok (var-get total-appointments))
)

(define-read-only (get-total-conflicts-found)
  (ok (var-get total-conflicts-found))
)

(define-read-only (get-total-excuses-generated)
  (ok (var-get total-excuses-generated))
)

(define-read-only (check-availability (appointment-id uint) (target-start uint) (target-end uint))
  (match (map-get? appointments { appointment-id: appointment-id })
    apt
      (ok {
        has-conflict: (check-time-overlap (get start-time apt) (get end-time apt) target-start target-end),
        is-available: (get is-available-for-excuse apt)
      })
    err-not-found
  )
)

(define-read-only (get-appointment-usage (appointment-id uint))
  (match (map-get? appointments { appointment-id: appointment-id })
    apt (ok (get times-used apt))
    err-not-found
  )
)

;; title: calendar-tetris-optimizer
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

