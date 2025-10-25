;; Buzzword Density Analyzer Contract
;; Analyzes meeting invites for corporate buzzword density and provides flagging mechanisms

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-threshold (err u103))
(define-constant err-invalid-score (err u104))
(define-constant err-unauthorized (err u105))

;; Define buzzword scores (higher = more annoying)
(define-constant buzzword-synergy u10)
(define-constant buzzword-circle-back u8)
(define-constant buzzword-touch-base u7)
(define-constant buzzword-leverage u6)
(define-constant buzzword-bandwidth u9)
(define-constant buzzword-deep-dive u8)
(define-constant buzzword-low-hanging-fruit u10)
(define-constant buzzword-move-needle u7)
(define-constant buzzword-paradigm-shift u10)
(define-constant buzzword-actionable u6)

;; Data Variables
(define-data-var global-threshold uint u25)
(define-data-var total-analyses uint u0)
(define-data-var total-flagged uint u0)

;; Data Maps
(define-map invite-analyses
  { invite-id: uint }
  {
    analyzer: principal,
    buzzword-score: uint,
    total-words: uint,
    density-percentage: uint,
    is-flagged: bool,
    timestamp: uint,
    synergy-count: uint,
    circle-back-count: uint,
    touch-base-count: uint
  }
)

(define-map user-thresholds
  { user: principal }
  { threshold: uint }
)

(define-map user-statistics
  { user: principal }
  {
    total-analyzed: uint,
    total-flagged: uint,
    highest-score: uint
  }
)

(define-map buzzword-registry
  { buzzword: (string-ascii 50) }
  { score: uint, occurrence-count: uint }
)

;; Private Functions

(define-private (calculate-density (buzzword-score uint) (total-words uint))
  (if (> total-words u0)
    (/ (* buzzword-score u100) total-words)
    u0
  )
)

(define-private (should-flag (density uint) (user principal))
  (let
    (
      (threshold (default-to (var-get global-threshold)
                            (get threshold (map-get? user-thresholds { user: user }))))
    )
    (>= density threshold)
  )
)

(define-private (update-user-stats (user principal) (score uint) (is-flagged bool))
  (let
    (
      (current-stats (default-to
        { total-analyzed: u0, total-flagged: u0, highest-score: u0 }
        (map-get? user-statistics { user: user })
      ))
    )
    (map-set user-statistics
      { user: user }
      {
        total-analyzed: (+ (get total-analyzed current-stats) u1),
        total-flagged: (if is-flagged (+ (get total-flagged current-stats) u1) (get total-flagged current-stats)),
        highest-score: (if (> score (get highest-score current-stats)) score (get highest-score current-stats))
      }
    )
    true
  )
)

;; Public Functions

(define-public (analyze-invite
  (invite-id uint)
  (synergy-count uint)
  (circle-back-count uint)
  (touch-base-count uint)
  (total-words uint)
)
  (let
    (
      (buzzword-score (+ 
        (* synergy-count buzzword-synergy)
        (* circle-back-count buzzword-circle-back)
        (* touch-base-count buzzword-touch-base)
      ))
      (density (calculate-density buzzword-score total-words))
      (is-flagged (should-flag density tx-sender))
    )
    (asserts! (is-none (map-get? invite-analyses { invite-id: invite-id })) err-already-exists)
    (asserts! (> total-words u0) err-invalid-score)
    
    (map-set invite-analyses
      { invite-id: invite-id }
      {
        analyzer: tx-sender,
        buzzword-score: buzzword-score,
        total-words: total-words,
        density-percentage: density,
        is-flagged: is-flagged,
        timestamp: stacks-block-height,
        synergy-count: synergy-count,
        circle-back-count: circle-back-count,
        touch-base-count: touch-base-count
      }
    )
    
    (var-set total-analyses (+ (var-get total-analyses) u1))
    (if is-flagged (var-set total-flagged (+ (var-get total-flagged) u1)) true)
    (update-user-stats tx-sender buzzword-score is-flagged)
    
    (ok { score: buzzword-score, density: density, flagged: is-flagged })
  )
)

(define-public (set-user-threshold (threshold uint))
  (begin
    (asserts! (<= threshold u100) err-invalid-threshold)
    (map-set user-thresholds
      { user: tx-sender }
      { threshold: threshold }
    )
    (ok true)
  )
)

(define-public (set-global-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-threshold u100) err-invalid-threshold)
    (var-set global-threshold new-threshold)
    (ok true)
  )
)

(define-public (flag-invite-manually (invite-id uint))
  (let
    (
      (analysis (unwrap! (map-get? invite-analyses { invite-id: invite-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get analyzer analysis)) err-unauthorized)
    (map-set invite-analyses
      { invite-id: invite-id }
      (merge analysis { is-flagged: true })
    )
    (ok true)
  )
)

(define-public (unflag-invite (invite-id uint))
  (let
    (
      (analysis (unwrap! (map-get? invite-analyses { invite-id: invite-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get analyzer analysis)) err-unauthorized)
    (map-set invite-analyses
      { invite-id: invite-id }
      (merge analysis { is-flagged: false })
    )
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-analysis-result (invite-id uint))
  (ok (map-get? invite-analyses { invite-id: invite-id }))
)

(define-read-only (get-user-threshold (user principal))
  (ok (default-to (var-get global-threshold)
                 (get threshold (map-get? user-thresholds { user: user }))))
)

(define-read-only (get-global-threshold)
  (ok (var-get global-threshold))
)

(define-read-only (get-user-statistics (user principal))
  (ok (map-get? user-statistics { user: user }))
)

(define-read-only (get-total-analyses)
  (ok (var-get total-analyses))
)

(define-read-only (get-total-flagged)
  (ok (var-get total-flagged))
)

(define-read-only (is-invite-flagged (invite-id uint))
  (ok (get is-flagged (default-to
    { analyzer: contract-owner, buzzword-score: u0, total-words: u0, 
      density-percentage: u0, is-flagged: false, timestamp: u0,
      synergy-count: u0, circle-back-count: u0, touch-base-count: u0 }
    (map-get? invite-analyses { invite-id: invite-id })
  )))
)

(define-read-only (get-density-percentage (invite-id uint))
  (match (map-get? invite-analyses { invite-id: invite-id })
    analysis (ok (get density-percentage analysis))
    err-not-found
  )
)

;; title: buzzword-density-analyzer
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

