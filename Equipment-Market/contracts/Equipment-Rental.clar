;; Equipment Tokenization and Peer-to-Peer Rental Platform Contract
;; This smart contract enables equipment owners to tokenize physical assets as blockchain tokens,
;; establish fractional ownership structures, and facilitate automated peer-to-peer rentals with
;; built-in escrow services, payment processing, and comprehensive dispute resolution mechanisms.

(define-constant contract-owner tx-sender)

;; Error codes for contract operations
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-ASSET-NOT-FOUND (err u101))
(define-constant ERR-ASSET-ALREADY-EXISTS (err u102))
(define-constant ERR-INSUFFICIENT-BALANCE (err u103))
(define-constant ERR-ACTIVE-RENTAL-EXISTS (err u104))
(define-constant ERR-RENTAL-PERIOD-ENDED (err u105))
(define-constant ERR-PAYMENT-AMOUNT-INVALID (err u106))
(define-constant ERR-DURATION-INVALID (err u107))
(define-constant ERR-PAYMENT-OVERDUE (err u108))
(define-constant ERR-ASSET-NOT-AVAILABLE (err u109))
(define-constant ERR-STATUS-INVALID (err u110))
(define-constant ERR-INPUT-VALIDATION-FAILED (err u111))

;; Asset availability status codes
(define-constant ASSET-STATUS-AVAILABLE u0)
(define-constant ASSET-STATUS-RENTED u1)
(define-constant ASSET-STATUS-MAINTENANCE u2)
(define-constant ASSET-STATUS-RETIRED u3)

;; Rental agreement status codes
(define-constant RENTAL-STATUS-ACTIVE u0)
(define-constant RENTAL-STATUS-COMPLETED u1)
(define-constant RENTAL-STATUS-CANCELLED u2)
(define-constant RENTAL-STATUS-DEFAULTED u3)

;; Payment transaction status codes
(define-constant PAYMENT-STATUS-PENDING u0)
(define-constant PAYMENT-STATUS-COMPLETED u1)
(define-constant PAYMENT-STATUS-LATE u2)

;; Platform configuration parameters
(define-data-var asset-id-counter uint u1)
(define-data-var rental-id-counter uint u1)
(define-data-var platform-fee-basis-points uint u250)
(define-data-var maximum-rental-period uint u31536000)

;; Primary asset registry storing equipment details and ownership information
(define-map asset-registry
  { asset-id: uint }
  {
    owner: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    daily-rate: uint,
    deposit-required: uint,
    current-status: uint,
    created-at-height: uint,
    total-earnings: uint,
    maintenance-expenses: uint
  }
)

;; Rental agreement storage with comprehensive lease terms and payment tracking
(define-map rental-agreements
  { rental-id: uint }
  {
    asset-id: uint,
    renter: principal,
    owner: principal,
    start-block: uint,
    end-block: uint,
    daily-rate: uint,
    total-cost: uint,
    deposit-held: uint,
    status: uint,
    total-payments: uint,
    last-payment-block: uint
  }
)

;; Token balance tracking for fractional ownership distribution
(define-map token-balances
  { asset-id: uint, holder: principal }
  { balance: uint }
)

;; Total token supply tracker for each tokenized asset
(define-map token-supply
  { asset-id: uint }
  { total-supply: uint }
)

;; Payment history log for audit and tracking purposes
(define-map payment-records
  { rental-id: uint, payment-index: uint }
  {
    amount: uint,
    paid-at-block: uint,
    due-at-block: uint,
    status: uint
  }
)

;; User account balances within the platform ecosystem
(define-map account-balances
  { account-holder: principal }
  { available-balance: uint }
)

;; Asset reputation system tracking ratings and reviews
(define-map asset-ratings
  { asset-id: uint }
  {
    total-score: uint,
    review-count: uint,
    average-rating: uint
  }
)

;; Administrative access control registry
(define-map platform-administrators
  { admin-address: principal }
  { is-admin: bool }
)

;; Retrieves complete asset information from registry
(define-read-only (get-asset-details (asset-id uint))
  (map-get? asset-registry { asset-id: asset-id })
)

;; Retrieves rental agreement details by rental ID
(define-read-only (get-rental-details (rental-id uint))
  (map-get? rental-agreements { rental-id: rental-id })
)

;; Returns token balance for specific holder and asset combination
(define-read-only (get-token-balance (asset-id uint) (holder principal))
  (default-to u0 
    (get balance 
      (map-get? token-balances 
        { asset-id: asset-id, holder: holder })))
)

;; Returns total circulating token supply for an asset
(define-read-only (get-total-supply (asset-id uint))
  (default-to u0 
    (get total-supply 
      (map-get? token-supply { asset-id: asset-id })))
)

;; Returns available balance for user account
(define-read-only (get-account-balance (user principal))
  (default-to u0 
    (get available-balance 
      (map-get? account-balances { account-holder: user })))
)

;; Returns rating information for specific asset
(define-read-only (get-asset-rating (asset-id uint))
  (map-get? asset-ratings { asset-id: asset-id })
)

;; Returns current platform fee percentage in basis points
(define-read-only (get-platform-fee)
  (var-get platform-fee-basis-points)
)

;; Calculates total rental cost based on daily rate and duration
(define-read-only (calculate-rental-cost (daily-rate uint) (duration-blocks uint))
  (let ((number-of-days (/ duration-blocks u86400)))
    (* daily-rate number-of-days)
  )
)

;; Checks if rental agreement has passed its end date
(define-read-only (is-rental-expired (rental-id uint))
  (match (get-rental-details rental-id)
    rental-data 
    (and 
      (is-eq (get status rental-data) RENTAL-STATUS-ACTIVE)
      (> burn-block-height (get end-block rental-data))
    )
    false
  )
)

;; Returns platform availability status for marketplace operations
(define-read-only (is-platform-operational)
  true
)

;; Validates if user has administrative permissions
(define-private (has-admin-access (user principal))
  (or 
    (is-eq user contract-owner)
    (default-to false 
      (get is-admin 
        (map-get? platform-administrators { admin-address: user })))
  )
)

;; Calculates platform service fee from transaction amount
(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-basis-points)) u10000)
)

;; Executes internal balance transfer between accounts
(define-private (execute-balance-transfer (sender principal) (recipient principal) (amount uint))
  (let ((sender-balance (get-account-balance sender)))
    (if (and (>= sender-balance amount) (> amount u0))
      (begin
        (map-set account-balances 
          { account-holder: sender } 
          { available-balance: (- sender-balance amount) })
        (map-set account-balances 
          { account-holder: recipient } 
          { available-balance: (+ (get-account-balance recipient) amount) })
        (ok true)
      )
      ERR-INSUFFICIENT-BALANCE
    )
  )
)

;; Mints new ownership tokens for asset holder
(define-private (mint-tokens (asset-id uint) (recipient principal) (amount uint))
  (if (> amount u0)
    (let (
      (current-balance (get-token-balance asset-id recipient))
      (current-supply (get-total-supply asset-id))
    )
      (map-set token-balances
        { asset-id: asset-id, holder: recipient }
        { balance: (+ current-balance amount) })
      (map-set token-supply
        { asset-id: asset-id }
        { total-supply: (+ current-supply amount) })
      (ok true)
    )
    ERR-PAYMENT-AMOUNT-INVALID
  )
)

;; Burns tokens from holder's balance
(define-private (burn-tokens (asset-id uint) (holder principal) (amount uint))
  (let (
    (holder-balance (get-token-balance asset-id holder))
    (current-supply (get-total-supply asset-id))
  )
    (if (and (>= holder-balance amount) (> amount u0))
      (begin
        (map-set token-balances
          { asset-id: asset-id, holder: holder }
          { balance: (- holder-balance amount) })
        (map-set token-supply
          { asset-id: asset-id }
          { total-supply: (- current-supply amount) })
        (ok true)
      )
      ERR-INSUFFICIENT-BALANCE
    )
  )
)

;; Validates description string meets length requirements
(define-private (is-description-valid (text (string-ascii 500)))
  (and (> (len text) u0) (<= (len text) u500))
)

;; Validates category string format and length
(define-private (is-category-valid (text (string-ascii 50)))
  (and (> (len text) u0) (<= (len text) u50))
)

;; Validates title string meets requirements
(define-private (is-title-valid (text (string-ascii 100)))
  (and (> (len text) u0) (<= (len text) u100))
)

;; Validates asset status code is within acceptable range
(define-private (is-status-valid (status uint))
  (or (is-eq status ASSET-STATUS-AVAILABLE)
      (is-eq status ASSET-STATUS-RENTED)
      (is-eq status ASSET-STATUS-MAINTENANCE)
      (is-eq status ASSET-STATUS-RETIRED))
)

;; Validates rating value falls within acceptable range
(define-private (is-rating-valid (rating uint))
  (and (>= rating u1) (<= rating u5))
)

;; Registers new equipment asset and creates initial token supply
(define-public (register-asset 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (category (string-ascii 50))
  (daily-rate uint)
  (deposit uint)
  (initial-tokens uint))
  (let ((new-id (var-get asset-id-counter))
        (created-at burn-block-height))
    
    (asserts! (is-title-valid title) ERR-INPUT-VALIDATION-FAILED)
    (asserts! (is-description-valid description) ERR-INPUT-VALIDATION-FAILED)
    (asserts! (is-category-valid category) ERR-INPUT-VALIDATION-FAILED)
    (asserts! (> daily-rate u0) ERR-PAYMENT-AMOUNT-INVALID)
    (asserts! (>= deposit u0) ERR-INPUT-VALIDATION-FAILED)
    (asserts! (> initial-tokens u0) ERR-PAYMENT-AMOUNT-INVALID)
    
    (begin
      (map-set asset-registry
        { asset-id: new-id }
        {
          owner: tx-sender,
          title: title,
          description: description,
          category: category,
          daily-rate: daily-rate,
          deposit-required: deposit,
          current-status: ASSET-STATUS-AVAILABLE,
          created-at-height: created-at,
          total-earnings: u0,
          maintenance-expenses: u0
        })
      
      (unwrap! (mint-tokens new-id tx-sender initial-tokens) ERR-PAYMENT-AMOUNT-INVALID)
      
      (var-set asset-id-counter (+ new-id u1))
      (ok new-id)
    )
  )
)

;; Initiates new rental agreement with escrow deposit
(define-public (create-rental 
  (asset-id uint)
  (duration uint))
  (let (
    (asset (unwrap! (get-asset-details asset-id) ERR-ASSET-NOT-FOUND))
    (new-rental-id (var-get rental-id-counter))
    (start-block burn-block-height)
    (end-block (+ burn-block-height duration))
    (total-cost (calculate-rental-cost (get daily-rate asset) duration))
    (deposit (get deposit-required asset))
    (total-payment (+ total-cost deposit))
  )
    (asserts! (is-eq (get current-status asset) ASSET-STATUS-AVAILABLE) ERR-ASSET-NOT-AVAILABLE)
    (asserts! (<= duration (var-get maximum-rental-period)) ERR-DURATION-INVALID)
    (asserts! (> duration u0) ERR-DURATION-INVALID)
    (asserts! (>= (get-account-balance tx-sender) total-payment) ERR-INSUFFICIENT-BALANCE)
    
    (begin
      (unwrap! (execute-balance-transfer 
        tx-sender 
        (get owner asset) 
        total-cost) ERR-INSUFFICIENT-BALANCE)
      
      (unwrap! (execute-balance-transfer 
        tx-sender 
        (as-contract tx-sender) 
        deposit) ERR-INSUFFICIENT-BALANCE)
      
      (map-set asset-registry
        { asset-id: asset-id }
        (merge asset { current-status: ASSET-STATUS-RENTED }))
      
      (map-set rental-agreements
        { rental-id: new-rental-id }
        {
          asset-id: asset-id,
          renter: tx-sender,
          owner: (get owner asset),
          start-block: start-block,
          end-block: end-block,
          daily-rate: (get daily-rate asset),
          total-cost: total-cost,
          deposit-held: deposit,
          status: RENTAL-STATUS-ACTIVE,
          total-payments: total-cost,
          last-payment-block: start-block
        })
      
      (var-set rental-id-counter (+ new-rental-id u1))
      (ok new-rental-id)
    )
  )
)

;; Finalizes rental agreement and releases deposit to renter
(define-public (complete-rental (rental-id uint))
  (let (
    (rental (unwrap! (get-rental-details rental-id) ERR-ASSET-NOT-FOUND))
    (asset (unwrap! (get-asset-details (get asset-id rental)) ERR-ASSET-NOT-FOUND))
  )
    (asserts! (is-eq (get renter rental) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get status rental) RENTAL-STATUS-ACTIVE) ERR-STATUS-INVALID)
    
    (begin
      (unwrap! (execute-balance-transfer 
        (as-contract tx-sender) 
        tx-sender 
        (get deposit-held rental)) ERR-INSUFFICIENT-BALANCE)
      
      (map-set rental-agreements
        { rental-id: rental-id }
        (merge rental { status: RENTAL-STATUS-COMPLETED }))
      
      (map-set asset-registry
        { asset-id: (get asset-id rental) }
        (merge asset { 
          current-status: ASSET-STATUS-AVAILABLE,
          total-earnings: (+ (get total-earnings asset) 
            (get total-cost rental))
        }))
      
      (ok true)
    )
  )
)

;; Terminates active rental with deposit penalty distribution
(define-public (cancel-rental (rental-id uint))
  (let (
    (rental (unwrap! (get-rental-details rental-id) ERR-ASSET-NOT-FOUND))
    (asset (unwrap! (get-asset-details (get asset-id rental)) ERR-ASSET-NOT-FOUND))
  )
    (asserts! (or 
      (is-eq (get renter rental) tx-sender)
      (is-eq (get owner rental) tx-sender)
      (has-admin-access tx-sender)) ERR-UNAUTHORIZED-ACCESS)
    
    (begin
      (let ((penalty (/ (get deposit-held rental) u2))
            (refund (- (get deposit-held rental) penalty)))
        (unwrap! (execute-balance-transfer 
          (as-contract tx-sender) 
          (get owner rental) 
          penalty) ERR-INSUFFICIENT-BALANCE)
        (unwrap! (execute-balance-transfer 
          (as-contract tx-sender) 
          (get renter rental) 
          refund) ERR-INSUFFICIENT-BALANCE)
      )
      
      (map-set rental-agreements
        { rental-id: rental-id }
        (merge rental { status: RENTAL-STATUS-CANCELLED }))
      
      (map-set asset-registry
        { asset-id: (get asset-id rental) }
        (merge asset { current-status: ASSET-STATUS-AVAILABLE }))
      
      (ok true)
    )
  )
)

;; Transfers ownership tokens between users
(define-public (transfer-tokens 
  (asset-id uint)
  (recipient principal)
  (amount uint))
  (let ((sender-balance (get-token-balance asset-id tx-sender)))
    (asserts! (is-some (get-asset-details asset-id)) ERR-ASSET-NOT-FOUND)
    (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (> amount u0) ERR-PAYMENT-AMOUNT-INVALID)
    (asserts! (not (is-eq recipient 'SP000000000000000000002Q6VF78)) ERR-INPUT-VALIDATION-FAILED)
    
    (begin
      (unwrap! (burn-tokens asset-id tx-sender amount) ERR-INSUFFICIENT-BALANCE)
      (unwrap! (mint-tokens asset-id recipient amount) ERR-PAYMENT-AMOUNT-INVALID)
      (ok true)
    )
  )
)

;; Submits rating and review for rented asset
(define-public (rate-asset (asset-id uint) (rating uint))
  (let (
    (asset (unwrap! (get-asset-details asset-id) ERR-ASSET-NOT-FOUND))
    (current-rating (default-to 
      { total-score: u0, review-count: u0, average-rating: u0 }
      (get-asset-rating asset-id)))
  )
    (asserts! (is-rating-valid rating) ERR-PAYMENT-AMOUNT-INVALID)
    (asserts! (> asset-id u0) ERR-INPUT-VALIDATION-FAILED)
    
    (let (
      (new-total (+ (get total-score current-rating) rating))
      (new-count (+ (get review-count current-rating) u1))
      (new-average (/ new-total new-count))
    )
      (map-set asset-ratings
        { asset-id: asset-id }
        {
          total-score: new-total,
          review-count: new-count,
          average-rating: new-average
        })
      (ok true)
    )
  )
)

;; Deposits STX into user's platform account
(define-public (deposit-to-account (amount uint))
  (begin
    (asserts! (> amount u0) ERR-PAYMENT-AMOUNT-INVALID)
    (match (stx-transfer? amount tx-sender (as-contract tx-sender))
      success (begin
        (map-set account-balances 
          { account-holder: tx-sender } 
          { available-balance: (+ (get-account-balance tx-sender) amount) })
        (ok true))
      error ERR-INSUFFICIENT-BALANCE)
  )
)

;; Withdraws STX from user's platform account
(define-public (withdraw-from-account (amount uint))
  (let ((balance (get-account-balance tx-sender))
        (user tx-sender))
    (asserts! (> amount u0) ERR-PAYMENT-AMOUNT-INVALID)
    (asserts! (>= balance amount) ERR-INSUFFICIENT-BALANCE)
    
    (match (as-contract (stx-transfer? amount tx-sender user))
      success (begin
        (map-set account-balances 
          { account-holder: user } 
          { available-balance: (- balance amount) })
        (ok true))
      error ERR-INSUFFICIENT-BALANCE)
  )
)

;; Updates asset availability status by owner
(define-public (update-asset-status (asset-id uint) (new-status uint))
  (let ((asset (unwrap! (get-asset-details asset-id) ERR-ASSET-NOT-FOUND)))
    (asserts! (is-eq (get owner asset) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-status-valid new-status) ERR-INPUT-VALIDATION-FAILED)
    
    (begin
      (map-set asset-registry
        { asset-id: asset-id }
        (merge asset { current-status: new-status }))
      (ok true)
    )
  )
)

;; Enables emergency maintenance mode for asset
(define-public (set-maintenance-mode (asset-id uint))
  (let ((asset (unwrap! (get-asset-details asset-id) ERR-ASSET-NOT-FOUND)))
    (asserts! (or 
      (is-eq (get owner asset) tx-sender) 
      (has-admin-access tx-sender)) ERR-UNAUTHORIZED-ACCESS)
    
    (map-set asset-registry
      { asset-id: asset-id }
      (merge asset { current-status: ASSET-STATUS-MAINTENANCE }))
    (ok true)
  )
)

;; Grants administrator privileges to specified address
(define-public (add-administrator (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (is-eq new-admin 'SP000000000000000000002Q6VF78)) ERR-INPUT-VALIDATION-FAILED)
    
    (map-set platform-administrators 
      { admin-address: new-admin } 
      { is-admin: true })
    (ok true)
  )
)

;; Revokes administrator privileges from specified address
(define-public (remove-administrator (admin principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (is-eq admin 'SP000000000000000000002Q6VF78)) ERR-INPUT-VALIDATION-FAILED)
    
    (map-set platform-administrators 
      { admin-address: admin } 
      { is-admin: false })
    (ok true)
  )
)

;; Adjusts platform service fee percentage
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= new-fee u1000) ERR-PAYMENT-AMOUNT-INVALID)
    
    (var-set platform-fee-basis-points new-fee)
    (ok true)
  )
)