;; Grocery Store Willpower Failure Tracker Contract
;; Maximizes meal-related guilt through nutritional awareness tracking

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-SCORE (err u101))
(define-constant ERR-ITEM-NOT-FOUND (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-INPUT (err u104))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Data structures for tracking shopping deviations
(define-map shopping-deviations
  { user: principal, deviation-id: uint }
  {
    planned-item: (string-ascii 64),
    actual-item: (string-ascii 64),
    deviation-score: uint,
    timestamp: uint,
    store-location: (string-ascii 128),
    guilt-factor: uint,
    cost-difference: int
  }
)

;; User willpower statistics
(define-map user-willpower-stats
  principal
  {
    total-deviations: uint,
    willpower-score: uint,
    worst-deviation-score: uint,
    total-guilt-accumulated: uint,
    healthy-choices-abandoned: uint,
    last-deviation-timestamp: uint
  }
)

;; Store analytics data
(define-map store-failure-rates
  (string-ascii 128)
  {
    total-failures: uint,
    average-deviation-score: uint,
    most-common-failure: (string-ascii 64),
    guilt-concentration: uint
  }
)

;; Global deviation counter
(define-data-var deviation-counter uint u0)

;; Global platform statistics
(define-data-var total-platform-deviations uint u0)
(define-data-var total-guilt-generated uint u0)
(define-data-var most-guilty-user principal 'SP000000000000000000002Q6VF78)

;; Shopping list items registry
(define-map healthy-items-registry
  (string-ascii 64)
  {
    nutrition-score: uint,
    guilt-prevention-value: uint,
    abandonment-frequency: uint
  }
)

;; Convenience food penalty registry
(define-map convenience-food-penalties
  (string-ascii 64)
  {
    guilt-multiplier: uint,
    health-impact-score: uint,
    regret-intensity: uint,
    addiction-potential: uint
  }
)

;; Public function to track a shopping deviation
(define-public (track-shopping-deviation
    (planned-item (string-ascii 64))
    (actual-item (string-ascii 64))
    (deviation-score uint)
    (store-location (string-ascii 128))
    (cost-difference int)
  )
  (let
    (
      (current-deviation-id (+ (var-get deviation-counter) u1))
      (user-principal tx-sender)
      (calculated-guilt-factor (calculate-guilt-factor deviation-score cost-difference))
      (current-stats (default-to 
        { total-deviations: u0, willpower-score: u100, worst-deviation-score: u0, 
          total-guilt-accumulated: u0, healthy-choices-abandoned: u0, last-deviation-timestamp: u0 }
        (map-get? user-willpower-stats user-principal)
      ))
    )
    (asserts! (> deviation-score u0) ERR-INVALID-SCORE)
    (asserts! (<= deviation-score u10) ERR-INVALID-SCORE)
    (asserts! (> (len planned-item) u0) ERR-INVALID-INPUT)
    (asserts! (> (len actual-item) u0) ERR-INVALID-INPUT)
    
    ;; Record the deviation
    (map-set shopping-deviations
      { user: user-principal, deviation-id: current-deviation-id }
      {
        planned-item: planned-item,
        actual-item: actual-item,
        deviation-score: deviation-score,
        timestamp: stacks-block-height,
        store-location: store-location,
        guilt-factor: calculated-guilt-factor,
        cost-difference: cost-difference
      }
    )
    
    ;; Update user statistics
    (map-set user-willpower-stats user-principal
      {
        total-deviations: (+ (get total-deviations current-stats) u1),
        willpower-score: (calculate-new-willpower-score 
          (get willpower-score current-stats) deviation-score),
        worst-deviation-score: (if (> deviation-score (get worst-deviation-score current-stats))
          deviation-score (get worst-deviation-score current-stats)),
        total-guilt-accumulated: (+ (get total-guilt-accumulated current-stats) calculated-guilt-factor),
        healthy-choices-abandoned: (+ (get healthy-choices-abandoned current-stats) u1),
        last-deviation-timestamp: stacks-block-height
      }
    )
    
    ;; Update global counters
    (var-set deviation-counter current-deviation-id)
    (var-set total-platform-deviations (+ (var-get total-platform-deviations) u1))
    (var-set total-guilt-generated (+ (var-get total-guilt-generated) calculated-guilt-factor))
    
    ;; Update store failure rates
    (update-store-failure-rates store-location deviation-score actual-item)
    
    ;; Update healthy items abandonment frequency
    (increment-abandonment-frequency planned-item)
    
    (ok current-deviation-id)
  )
)

;; Calculate guilt factor based on deviation score and cost difference
(define-private (calculate-guilt-factor (deviation-score uint) (cost-difference int))
  (let
    (
      (base-guilt (* deviation-score u10))
      (cost-guilt (if (> cost-difference 0) (to-uint cost-difference) u0))
    )
    (+ base-guilt cost-guilt)
  )
)

;; Calculate new willpower score after a deviation
(define-private (calculate-new-willpower-score (current-score uint) (deviation-score uint))
  (let
    (
      (penalty (/ (* deviation-score u100) u10))
      (new-score (if (> current-score penalty) (- current-score penalty) u0))
    )
    (if (> new-score u100) u100 new-score)
  )
)

;; Update store failure rates
(define-private (update-store-failure-rates 
    (store-location (string-ascii 128))
    (deviation-score uint)
    (failed-item (string-ascii 64))
  )
  (let
    (
      (current-store-stats (default-to
        { total-failures: u0, average-deviation-score: u0, 
          most-common-failure: "", guilt-concentration: u0 }
        (map-get? store-failure-rates store-location)
      ))
    )
    (map-set store-failure-rates store-location
      {
        total-failures: (+ (get total-failures current-store-stats) u1),
        average-deviation-score: (/ 
          (+ (* (get average-deviation-score current-store-stats) 
                (get total-failures current-store-stats)) 
             deviation-score)
          (+ (get total-failures current-store-stats) u1)),
        most-common-failure: failed-item,
        guilt-concentration: (+ (get guilt-concentration current-store-stats) deviation-score)
      }
    )
  )
)

;; Increment abandonment frequency for healthy items
(define-private (increment-abandonment-frequency (item (string-ascii 64)))
  (let
    (
      (current-stats (default-to
        { nutrition-score: u0, guilt-prevention-value: u0, abandonment-frequency: u0 }
        (map-get? healthy-items-registry item)
      ))
    )
    (map-set healthy-items-registry item
      {
        nutrition-score: (get nutrition-score current-stats),
        guilt-prevention-value: (get guilt-prevention-value current-stats),
        abandonment-frequency: (+ (get abandonment-frequency current-stats) u1)
      }
    )
  )
)

;; Get user willpower statistics
(define-read-only (get-user-willpower-stats (user principal))
  (map-get? user-willpower-stats user)
)

;; Get shopping deviation details
(define-read-only (get-shopping-deviation (user principal) (deviation-id uint))
  (map-get? shopping-deviations { user: user, deviation-id: deviation-id })
)

;; Calculate user's guilt shame index
(define-read-only (calculate-guilt-shame-index (user principal))
  (match (map-get? user-willpower-stats user)
    user-stats (ok {
      guilt-index: (/ (get total-guilt-accumulated user-stats) 
                     (if (> (get total-deviations user-stats) u0) 
                         (get total-deviations user-stats) u1)),
      shame-level: (if (< (get willpower-score user-stats) u20) "MAXIMUM_SHAME"
                      (if (< (get willpower-score user-stats) u50) "HIGH_SHAME"
                         (if (< (get willpower-score user-stats) u80) "MODERATE_SHAME" "LOW_SHAME"))),
      total-regret-points: (get total-guilt-accumulated user-stats)
    })
    ERR-ITEM-NOT-FOUND
  )
)

;; Get store failure analytics
(define-read-only (get-store-analytics (store-location (string-ascii 128)))
  (map-get? store-failure-rates store-location)
)

;; Get platform-wide guilt statistics
(define-read-only (get-platform-guilt-stats)
  (ok {
    total-deviations: (var-get total-platform-deviations),
    total-guilt-generated: (var-get total-guilt-generated),
    average-guilt-per-deviation: (if (> (var-get total-platform-deviations) u0)
      (/ (var-get total-guilt-generated) (var-get total-platform-deviations)) u0),
    most-guilty-user: (var-get most-guilty-user)
  })
)

;; Add healthy item to registry (admin only)
(define-public (register-healthy-item 
    (item (string-ascii 64))
    (nutrition-score uint)
    (guilt-prevention-value uint)
  )
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (<= nutrition-score u100) ERR-INVALID-SCORE)
    (asserts! (<= guilt-prevention-value u100) ERR-INVALID-SCORE)
    
    (map-set healthy-items-registry item
      {
        nutrition-score: nutrition-score,
        guilt-prevention-value: guilt-prevention-value,
        abandonment-frequency: u0
      }
    )
    (ok true)
  )
)

;; Register convenience food penalties (admin only)
(define-public (register-convenience-food-penalty
    (item (string-ascii 64))
    (guilt-multiplier uint)
    (health-impact-score uint)
    (regret-intensity uint)
    (addiction-potential uint)
  )
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (<= health-impact-score u100) ERR-INVALID-SCORE)
    (asserts! (<= regret-intensity u100) ERR-INVALID-SCORE)
    (asserts! (<= addiction-potential u100) ERR-INVALID-SCORE)
    
    (map-set convenience-food-penalties item
      {
        guilt-multiplier: guilt-multiplier,
        health-impact-score: health-impact-score,
        regret-intensity: regret-intensity,
        addiction-potential: addiction-potential
      }
    )
    (ok true)
  )
)

;; Get comprehensive user guilt report
(define-read-only (get-user-guilt-report (user principal))
  (match (map-get? user-willpower-stats user)
    user-stats (ok {
      willpower-score: (get willpower-score user-stats),
      total-deviations: (get total-deviations user-stats),
      guilt-accumulated: (get total-guilt-accumulated user-stats),
      worst-single-deviation: (get worst-deviation-score user-stats),
      healthy-choices-abandoned: (get healthy-choices-abandoned user-stats),
      days-since-last-failure: (if (> (get last-deviation-timestamp user-stats) u0)
        (- stacks-block-height (get last-deviation-timestamp user-stats)) u0),
      guilt-per-deviation: (if (> (get total-deviations user-stats) u0)
        (/ (get total-guilt-accumulated user-stats) (get total-deviations user-stats)) u0)
    })
    ERR-ITEM-NOT-FOUND
  )
)

;; title: grocery-store-willpower-failure-tracker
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

