;; Delivery App Spending Reality Calculator Contract
;; Converts food delivery habits into vacation fund opportunity costs

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-INVALID-AMOUNT (err u201))
(define-constant ERR-USER-NOT-FOUND (err u202))
(define-constant ERR-ALREADY-EXISTS (err u203))
(define-constant ERR-INVALID-FREQUENCY (err u204))
(define-constant ERR-CALCULATION-ERROR (err u205))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Constants for calculations
(define-constant WEEKS-PER-YEAR u52)
(define-constant MONTHS-PER-YEAR u12)
(define-constant DAYS-PER-WEEK u7)
(define-constant CENTS-PER-DOLLAR u100)

;; Data structures for delivery spending tracking
(define-map user-delivery-spending
  principal
  {
    total-spent: uint,
    total-orders: uint,
    average-order-value: uint,
    weekly-frequency: uint,
    monthly-spending: uint,
    yearly-projection: uint,
    most-expensive-order: uint,
    guilt-accumulation-rate: uint,
    last-order-timestamp: uint,
    preferred-platform: (string-ascii 32)
  }
)

;; Individual delivery transaction records
(define-map delivery-transactions
  { user: principal, transaction-id: uint }
  {
    amount: uint,
    platform: (string-ascii 32),
    timestamp: uint,
    order-type: (string-ascii 64),
    delivery-fee: uint,
    tip-amount: uint,
    convenience-penalty: uint,
    regret-intensity: uint
  }
)

;; Vacation fund opportunity costs
(define-map vacation-opportunity-costs
  principal
  {
    annual-delivery-spending: uint,
    equivalent-vacation-days: uint,
    luxury-hotel-nights: uint,
    flights-affordable: uint,
    dining-experiences-missed: uint,
    total-opportunity-cost: uint,
    regret-multiplier: uint
  }
)

;; Platform-specific analytics
(define-map platform-analytics
  (string-ascii 32)
  {
    total-users: uint,
    average-spending: uint,
    total-orders: uint,
    guilt-generation-rate: uint,
    addiction-coefficient: uint
  }
)

;; Global spending statistics
(define-data-var total-platform-spending uint u0)
(define-data-var transaction-counter uint u0)
(define-data-var highest-spender principal 'SP000000000000000000002Q6VF78)
(define-data-var total-vacation-opportunities-lost uint u0)

;; Vacation cost benchmarks (in cents)
(define-map vacation-benchmarks
  (string-ascii 32)
  {
    daily-cost: uint,
    luxury-multiplier: uint,
    experience-value: uint
  }
)

;; Public function to log a delivery purchase
(define-public (log-delivery-purchase
    (amount uint)
    (platform (string-ascii 32))
    (order-type (string-ascii 64))
    (delivery-fee uint)
    (tip-amount uint)
  )
  (let
    (
      (user-principal tx-sender)
      (transaction-id (+ (var-get transaction-counter) u1))
      (total-order-cost (+ (+ amount delivery-fee) tip-amount))
      (convenience-penalty (calculate-convenience-penalty total-order-cost))
      (current-stats (default-to
        { total-spent: u0, total-orders: u0, average-order-value: u0,
          weekly-frequency: u0, monthly-spending: u0, yearly-projection: u0,
          most-expensive-order: u0, guilt-accumulation-rate: u0,
          last-order-timestamp: u0, preferred-platform: "" }
        (map-get? user-delivery-spending user-principal)
      ))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (> (len platform) u0) ERR-INVALID-AMOUNT)
    
    ;; Record the transaction
    (map-set delivery-transactions
      { user: user-principal, transaction-id: transaction-id }
      {
        amount: amount,
        platform: platform,
        timestamp: stacks-block-height,
        order-type: order-type,
        delivery-fee: delivery-fee,
        tip-amount: tip-amount,
        convenience-penalty: convenience-penalty,
        regret-intensity: (calculate-regret-intensity total-order-cost)
      }
    )
    
    ;; Update user spending statistics
    (let
      (
        (new-total-spent (+ (get total-spent current-stats) total-order-cost))
        (new-total-orders (+ (get total-orders current-stats) u1))
        (new-average (/ new-total-spent new-total-orders))
        (time-since-last (if (> (get last-order-timestamp current-stats) u0)
          (- stacks-block-height (get last-order-timestamp current-stats)) u0))
      )
      (map-set user-delivery-spending user-principal
        {
          total-spent: new-total-spent,
          total-orders: new-total-orders,
          average-order-value: new-average,
          weekly-frequency: (calculate-weekly-frequency new-total-orders time-since-last),
          monthly-spending: (calculate-monthly-projection new-average new-total-orders),
          yearly-projection: (calculate-yearly-projection new-average new-total-orders),
          most-expensive-order: (if (> total-order-cost (get most-expensive-order current-stats))
            total-order-cost (get most-expensive-order current-stats)),
          guilt-accumulation-rate: (+ (get guilt-accumulation-rate current-stats) convenience-penalty),
          last-order-timestamp: stacks-block-height,
          preferred-platform: platform
        }
      )
    )
    
    ;; Update global statistics
    (var-set transaction-counter transaction-id)
    (var-set total-platform-spending (+ (var-get total-platform-spending) total-order-cost))
    
    ;; Update platform analytics
    (update-platform-analytics platform total-order-cost)
    
    ;; Calculate and update vacation opportunity costs
    (update-vacation-opportunity-costs user-principal)
    
    (ok transaction-id)
  )
)

;; Calculate convenience penalty based on order cost
(define-private (calculate-convenience-penalty (order-cost uint))
  (let
    (
      (base-penalty (/ order-cost u10))
      (luxury-penalty (if (> order-cost u5000) (/ order-cost u5) u0))
    )
    (+ base-penalty luxury-penalty)
  )
)

;; Calculate regret intensity based on spending
(define-private (calculate-regret-intensity (order-cost uint))
  (if (< order-cost u1000) u1
    (if (< order-cost u3000) u3
      (if (< order-cost u5000) u6
        (if (< order-cost u10000) u8 u10))))
)

;; Calculate weekly frequency based on order history
(define-private (calculate-weekly-frequency (total-orders uint) (time-span uint))
  (if (> time-span u0)
    (/ (* total-orders DAYS-PER-WEEK) (/ time-span DAYS-PER-WEEK))
    u0
  )
)

;; Calculate monthly spending projection
(define-private (calculate-monthly-projection (average-order uint) (total-orders uint))
  (if (> total-orders u0)
    (* average-order u4)  ;; Assuming 4 orders per month average
    u0
  )
)

;; Calculate yearly spending projection
(define-private (calculate-yearly-projection (average-order uint) (total-orders uint))
  (if (> total-orders u0)
    (* average-order WEEKS-PER-YEAR)  ;; Assuming 1 order per week
    u0
  )
)

;; Update platform analytics
(define-private (update-platform-analytics (platform (string-ascii 32)) (order-cost uint))
  (let
    (
      (current-analytics (default-to
        { total-users: u0, average-spending: u0, total-orders: u0,
          guilt-generation-rate: u0, addiction-coefficient: u0 }
        (map-get? platform-analytics platform)
      ))
    )
    (map-set platform-analytics platform
      {
        total-users: (get total-users current-analytics),
        average-spending: (/ (+ (* (get average-spending current-analytics)
                                  (get total-orders current-analytics))
                                order-cost)
                            (+ (get total-orders current-analytics) u1)),
        total-orders: (+ (get total-orders current-analytics) u1),
        guilt-generation-rate: (+ (get guilt-generation-rate current-analytics)
                                 (calculate-convenience-penalty order-cost)),
        addiction-coefficient: (calculate-addiction-coefficient order-cost)
      }
    )
  )
)

;; Calculate addiction coefficient
(define-private (calculate-addiction-coefficient (order-cost uint))
  (/ order-cost u100)  ;; Simple calculation based on spending
)

;; Update vacation opportunity costs for a user
(define-private (update-vacation-opportunity-costs (user principal))
  (match (map-get? user-delivery-spending user)
    user-stats
    (let
      (
        (annual-spending (get yearly-projection user-stats))
        (vacation-days (/ annual-spending u15000))  ;; $150 per vacation day
        (hotel-nights (/ annual-spending u20000))   ;; $200 per luxury hotel night
        (flights (/ annual-spending u50000))        ;; $500 per flight
        (dining-experiences (/ annual-spending u10000)) ;; $100 per fine dining experience
      )
      (map-set vacation-opportunity-costs user
        {
          annual-delivery-spending: annual-spending,
          equivalent-vacation-days: vacation-days,
          luxury-hotel-nights: hotel-nights,
          flights-affordable: flights,
          dining-experiences-missed: dining-experiences,
          total-opportunity-cost: (+ vacation-days hotel-nights flights dining-experiences),
          regret-multiplier: (calculate-regret-multiplier annual-spending)
        }
      )
      true
    )
    false
  )
)

;; Calculate regret multiplier based on annual spending
(define-private (calculate-regret-multiplier (annual-spending uint))
  (if (< annual-spending u50000) u1
    (if (< annual-spending u100000) u2
      (if (< annual-spending u200000) u5
        (if (< annual-spending u500000) u10 u20))))
)

;; Public function to calculate comprehensive opportunity cost report
(define-public (calculate-opportunity-cost
    (delivery-amount uint)
    (frequency uint)
    (duration uint)
  )
  (begin
    (asserts! (> delivery-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (> frequency u0) ERR-INVALID-FREQUENCY)
    (asserts! (> duration u0) ERR-INVALID-FREQUENCY)
    
    (let
      (
        (total-annual-cost (* (* delivery-amount frequency) duration))
        (vacation-equivalent (/ total-annual-cost u15000))
        (luxury-experiences (/ total-annual-cost u25000))
        (investment-potential (+ total-annual-cost (/ total-annual-cost u10)))
      )
      (ok {
        total-annual-delivery-cost: total-annual-cost,
        vacation-days-affordable: vacation-equivalent,
        luxury-experiences-missed: luxury-experiences,
        investment-growth-potential: investment-potential,
        regret-coefficient: (calculate-regret-multiplier total-annual-cost),
        guilt-score: (/ total-annual-cost u1000)
      })
    )
  )
)

;; Get user delivery spending statistics
(define-read-only (get-user-spending-stats (user principal))
  (map-get? user-delivery-spending user)
)

;; Get user's vacation opportunity costs
(define-read-only (get-vacation-opportunity-costs (user principal))
  (map-get? vacation-opportunity-costs user)
)

;; Get delivery transaction details
(define-read-only (get-delivery-transaction (user principal) (transaction-id uint))
  (map-get? delivery-transactions { user: user, transaction-id: transaction-id })
)

;; Get comprehensive spending report for user
(define-read-only (get-spending-report (user principal))
  (match (map-get? user-delivery-spending user)
    user-stats (match (map-get? vacation-opportunity-costs user)
      vacation-costs (ok {
        total-spent: (get total-spent user-stats),
        total-orders: (get total-orders user-stats),
        average-order: (get average-order-value user-stats),
        monthly-spending: (get monthly-spending user-stats),
        yearly-projection: (get yearly-projection user-stats),
        vacation-days-lost: (get equivalent-vacation-days vacation-costs),
        hotel-nights-affordable: (get luxury-hotel-nights vacation-costs),
        flights-missed: (get flights-affordable vacation-costs),
        guilt-accumulation: (get guilt-accumulation-rate user-stats),
        regret-multiplier: (get regret-multiplier vacation-costs),
        preferred-platform: (get preferred-platform user-stats)
      })
      ERR-USER-NOT-FOUND
    )
    ERR-USER-NOT-FOUND
  )
)

;; Get platform analytics
(define-read-only (get-platform-analytics (platform (string-ascii 32)))
  (map-get? platform-analytics platform)
)

;; Get global spending statistics
(define-read-only (get-global-spending-stats)
  (ok {
    total-platform-spending: (var-get total-platform-spending),
    total-transactions: (var-get transaction-counter),
    highest-spender: (var-get highest-spender),
    vacation-opportunities-lost: (var-get total-vacation-opportunities-lost),
    average-transaction: (if (> (var-get transaction-counter) u0)
      (/ (var-get total-platform-spending) (var-get transaction-counter)) u0)
  })
)

;; Calculate guilt shame ratio for spending habits
(define-read-only (calculate-guilt-shame-ratio (user principal))
  (match (map-get? user-delivery-spending user)
    user-stats (match (map-get? vacation-opportunity-costs user)
      vacation-costs (ok {
        guilt-per-dollar: (/ (get guilt-accumulation-rate user-stats)
                           (if (> (get total-spent user-stats) u0)
                               (get total-spent user-stats) u1)),
        shame-level: (if (> (get yearly-projection user-stats) u100000) "MAXIMUM_SHAME"
                       (if (> (get yearly-projection user-stats) u50000) "HIGH_SHAME"
                         (if (> (get yearly-projection user-stats) u20000) "MODERATE_SHAME" "LOW_SHAME"))),
        vacation-regret-index: (get regret-multiplier vacation-costs),
        opportunity-cost-ratio: (/ (get total-opportunity-cost vacation-costs) u100)
      })
      ERR-USER-NOT-FOUND
    )
    ERR-USER-NOT-FOUND
  )
)

;; Register vacation benchmark (admin only)
(define-public (register-vacation-benchmark
    (vacation-type (string-ascii 32))
    (daily-cost uint)
    (luxury-multiplier uint)
    (experience-value uint)
  )
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> daily-cost u0) ERR-INVALID-AMOUNT)
    
    (map-set vacation-benchmarks vacation-type
      {
        daily-cost: daily-cost,
        luxury-multiplier: luxury-multiplier,
        experience-value: experience-value
      }
    )
    (ok true)
  )
)

;; Get detailed financial impact analysis
(define-read-only (get-financial-impact-analysis (user principal))
  (match (map-get? user-delivery-spending user)
    user-stats (ok {
      current-monthly-burn: (get monthly-spending user-stats),
      annual-projection: (get yearly-projection user-stats),
      five-year-projection: (* (get yearly-projection user-stats) u5),
      investment-opportunity-lost: (* (get yearly-projection user-stats) u12), ;; 20% annual return over 5 years
      retirement-impact: (* (get yearly-projection user-stats) u50), ;; 40 years of compound growth
      guilt-interest-rate: (/ (get guilt-accumulation-rate user-stats) u100),
      financial-freedom-delay: (/ (get yearly-projection user-stats) u1000) ;; Years delayed
    })
    ERR-USER-NOT-FOUND
  )
)

;; title: delivery-app-spending-reality-calculator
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

