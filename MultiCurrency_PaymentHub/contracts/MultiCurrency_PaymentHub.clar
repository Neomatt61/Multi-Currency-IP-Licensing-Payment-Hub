;; Multi-Currency IP Licensing Payment Hub
;; A decentralized platform for managing IP licensing payments across multiple currencies

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-license-expired (err u106))
(define-constant err-license-not-active (err u107))
(define-constant err-payment-failed (err u108))
(define-constant err-invalid-currency (err u109))
(define-constant err-invalid-duration (err u110))

;; Data Variables
(define-data-var platform-fee-percentage uint u250) ;; 2.5% (basis points)
(define-data-var next-ip-id uint u1)
(define-data-var next-license-id uint u1)

;; Currency exchange rates (relative to STX, scaled by 1000000)
(define-map exchange-rates
    { currency: (string-ascii 10) }
    { rate: uint, last-updated: uint }
)

;; IP Assets Registry
(define-map ip-assets
    { ip-id: uint }
    {
        owner: principal,
        title: (string-utf8 256),
        description: (string-utf8 512),
        ip-type: (string-ascii 50), ;; patent, copyright, trademark, trade-secret
        created-at: uint,
        is-active: bool,
        total-revenue: uint
    }
)

;; IP Asset metadata
(define-map ip-metadata
    { ip-id: uint }
    {
        category: (string-ascii 50),
        jurisdiction: (string-ascii 50),
        registration-number: (string-ascii 100)
    }
)

;; License Agreements
(define-map licenses
    { license-id: uint }
    {
        ip-id: uint,
        licensor: principal,
        licensee: principal,
        license-type: (string-ascii 50), ;; exclusive, non-exclusive, sublicensable
        payment-amount: uint,
        currency: (string-ascii 10),
        payment-frequency: (string-ascii 20), ;; one-time, monthly, quarterly, annually
        start-time: uint,
        duration: uint, ;; in seconds
        is-active: bool,
        total-paid: uint,
        last-payment-time: uint
    }
)

;; Revenue splits for co-owners
(define-map revenue-splits
    { ip-id: uint, beneficiary: principal }
    { percentage: uint } ;; basis points (10000 = 100%)
)

;; Payment history
(define-map payment-records
    { payment-id: uint }
    {
        license-id: uint,
        payer: principal,
        recipient: principal,
        amount: uint,
        currency: (string-ascii 10),
        timestamp: uint,
        payment-type: (string-ascii 20) ;; initial, recurring, royalty
    }
)

(define-data-var next-payment-id uint u1)

;; User balances in different currencies
(define-map user-balances
    { user: principal, currency: (string-ascii 10) }
    { balance: uint }
)

;; Platform revenue tracking
(define-map platform-revenue
    { currency: (string-ascii 10) }
    { total: uint }
)

;; Read-only functions

(define-read-only (get-ip-asset (ip-id uint))
    (map-get? ip-assets { ip-id: ip-id })
)

(define-read-only (get-ip-metadata (ip-id uint))
    (map-get? ip-metadata { ip-id: ip-id })
)

(define-read-only (get-license (license-id uint))
    (map-get? licenses { license-id: license-id })
)

(define-read-only (get-exchange-rate (currency (string-ascii 10)))
    (map-get? exchange-rates { currency: currency })
)

(define-read-only (get-user-balance (user principal) (currency (string-ascii 10)))
    (default-to u0 
        (get balance (map-get? user-balances { user: user, currency: currency }))
    )
)

(define-read-only (get-revenue-split (ip-id uint) (beneficiary principal))
    (map-get? revenue-splits { ip-id: ip-id, beneficiary: beneficiary })
)

(define-read-only (get-platform-fee)
    (var-get platform-fee-percentage)
)

(define-read-only (calculate-platform-fee (amount uint))
    (/ (* amount (var-get platform-fee-percentage)) u10000)
)

(define-read-only (is-license-valid (license-id uint) (current-time uint))
    (match (map-get? licenses { license-id: license-id })
        license-data
            (and 
                (get is-active license-data)
                (>= current-time (get start-time license-data))
                (<= current-time (+ (get start-time license-data) (get duration license-data)))
            )
        false
    )
)

(define-read-only (get-payment-record (payment-id uint))
    (map-get? payment-records { payment-id: payment-id })
)

;; Private functions

(define-private (transfer-to-beneficiaries (ip-id uint) (amount uint) (currency (string-ascii 10)))
    (ok true)
)

;; Public functions

;; Initialize exchange rates (only owner)
(define-public (set-exchange-rate (currency (string-ascii 10)) (rate uint) (timestamp uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> rate u0) err-invalid-amount)
        (ok (map-set exchange-rates
            { currency: currency }
            { rate: rate, last-updated: timestamp }
        ))
    )
)

;; Register new IP asset
(define-public (register-ip-asset 
    (title (string-utf8 256))
    (description (string-utf8 512))
    (ip-type (string-ascii 50))
    (category (string-ascii 50))
    (jurisdiction (string-ascii 50))
    (registration-number (string-ascii 100))
    (created-time uint)
)
    (let
        (
            (new-ip-id (var-get next-ip-id))
        )
        (map-set ip-assets
            { ip-id: new-ip-id }
            {
                owner: tx-sender,
                title: title,
                description: description,
                ip-type: ip-type,
                created-at: created-time,
                is-active: true,
                total-revenue: u0
            }
        )
        (map-set ip-metadata
            { ip-id: new-ip-id }
            {
                category: category,
                jurisdiction: jurisdiction,
                registration-number: registration-number
            }
        )
        (var-set next-ip-id (+ new-ip-id u1))
        (ok new-ip-id)
    )
)

;; Add revenue split beneficiary
(define-public (add-revenue-split (ip-id uint) (beneficiary principal) (percentage uint))
    (let
        (
            (ip-asset (unwrap! (map-get? ip-assets { ip-id: ip-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner ip-asset)) err-unauthorized)
        (asserts! (<= percentage u10000) err-invalid-amount)
        (ok (map-set revenue-splits
            { ip-id: ip-id, beneficiary: beneficiary }
            { percentage: percentage }
        ))
    )
)

;; Create license agreement
(define-public (create-license
    (ip-id uint)
    (licensee principal)
    (license-type (string-ascii 50))
    (payment-amount uint)
    (currency (string-ascii 10))
    (payment-frequency (string-ascii 20))
    (start-time uint)
    (duration uint)
)
    (let
        (
            (ip-asset (unwrap! (map-get? ip-assets { ip-id: ip-id }) err-not-found))
            (new-license-id (var-get next-license-id))
        )
        (asserts! (is-eq tx-sender (get owner ip-asset)) err-unauthorized)
        (asserts! (get is-active ip-asset) err-license-not-active)
        (asserts! (> payment-amount u0) err-invalid-amount)
        (asserts! (> duration u0) err-invalid-duration)
        (asserts! (is-some (map-get? exchange-rates { currency: currency })) err-invalid-currency)
        
        (map-set licenses
            { license-id: new-license-id }
            {
                ip-id: ip-id,
                licensor: tx-sender,
                licensee: licensee,
                license-type: license-type,
                payment-amount: payment-amount,
                currency: currency,
                payment-frequency: payment-frequency,
                start-time: start-time,
                duration: duration,
                is-active: true,
                total-paid: u0,
                last-payment-time: u0
            }
        )
        (var-set next-license-id (+ new-license-id u1))
        (ok new-license-id)
    )
)

;; Deposit funds to user balance
(define-public (deposit-funds (currency (string-ascii 10)) (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (is-some (map-get? exchange-rates { currency: currency })) err-invalid-currency)
        
        (let
            (
                (current-balance (get-user-balance tx-sender currency))
                (new-balance (+ current-balance amount))
            )
            (map-set user-balances
                { user: tx-sender, currency: currency }
                { balance: new-balance }
            )
            (ok new-balance)
        )
    )
)

;; Make license payment
(define-public (make-payment (license-id uint) (payment-time uint))
    (let
        (
            (license-data (unwrap! (map-get? licenses { license-id: license-id }) err-not-found))
            (ip-asset (unwrap! (map-get? ip-assets { ip-id: (get ip-id license-data) }) err-not-found))
            (payment-amount (get payment-amount license-data))
            (currency (get currency license-data))
            (licensor (get licensor license-data))
            (licensee-balance (get-user-balance tx-sender currency))
            (platform-fee (calculate-platform-fee payment-amount))
            (net-payment (- payment-amount platform-fee))
            (new-payment-id (var-get next-payment-id))
        )
        ;; Validate payment
        (asserts! (is-eq tx-sender (get licensee license-data)) err-unauthorized)
        (asserts! (get is-active license-data) err-license-not-active)
        (asserts! (>= licensee-balance payment-amount) err-insufficient-balance)
        (asserts! (is-license-valid license-id payment-time) err-license-expired)
        
        ;; Deduct from licensee balance
        (map-set user-balances
            { user: tx-sender, currency: currency }
            { balance: (- licensee-balance payment-amount) }
        )
        
        ;; Add to licensor balance
        (let
            (
                (licensor-balance (get-user-balance licensor currency))
            )
            (map-set user-balances
                { user: licensor, currency: currency }
                { balance: (+ licensor-balance net-payment) }
            )
        )
        
        ;; Add platform fee to platform revenue
        (let
            (
                (current-platform-revenue (default-to u0 
                    (get total (map-get? platform-revenue { currency: currency }))))
            )
            (map-set platform-revenue
                { currency: currency }
                { total: (+ current-platform-revenue platform-fee) }
            )
        )
        
        ;; Update license payment info
        (map-set licenses
            { license-id: license-id }
            (merge license-data {
                total-paid: (+ (get total-paid license-data) payment-amount),
                last-payment-time: payment-time
            })
        )
        
        ;; Update IP asset revenue
        (map-set ip-assets
            { ip-id: (get ip-id license-data) }
            (merge ip-asset {
                total-revenue: (+ (get total-revenue ip-asset) net-payment)
            })
        )
        
        ;; Record payment
        (map-set payment-records
            { payment-id: new-payment-id }
            {
                license-id: license-id,
                payer: tx-sender,
                recipient: licensor,
                amount: payment-amount,
                currency: currency,
                timestamp: payment-time,
                payment-type: "recurring"
            }
        )
        
        (var-set next-payment-id (+ new-payment-id u1))
        (ok new-payment-id)
    )
)

;; Withdraw funds
(define-public (withdraw-funds (currency (string-ascii 10)) (amount uint))
    (let
        (
            (current-balance (get-user-balance tx-sender currency))
        )
        (asserts! (>= current-balance amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)
        
        (map-set user-balances
            { user: tx-sender, currency: currency }
            { balance: (- current-balance amount) }
        )
        (ok amount)
    )
)

;; Deactivate IP asset
(define-public (deactivate-ip-asset (ip-id uint))
    (let
        (
            (ip-asset (unwrap! (map-get? ip-assets { ip-id: ip-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner ip-asset)) err-unauthorized)
        
        (ok (map-set ip-assets
            { ip-id: ip-id }
            (merge ip-asset { is-active: false })
        ))
    )
)

;; Cancel license
(define-public (cancel-license (license-id uint))
    (let
        (
            (license-data (unwrap! (map-get? licenses { license-id: license-id }) err-not-found))
        )
        (asserts! 
            (or 
                (is-eq tx-sender (get licensor license-data))
                (is-eq tx-sender (get licensee license-data))
            ) 
            err-unauthorized
        )
        
        (ok (map-set licenses
            { license-id: license-id }
            (merge license-data { is-active: false })
        ))
    )
)

;; Update platform fee (owner only)
(define-public (update-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
        (ok (var-set platform-fee-percentage new-fee))
    )
)

;; Transfer IP ownership
(define-public (transfer-ip-ownership (ip-id uint) (new-owner principal))
    (let
        (
            (ip-asset (unwrap! (map-get? ip-assets { ip-id: ip-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner ip-asset)) err-unauthorized)
        
        (ok (map-set ip-assets
            { ip-id: ip-id }
            (merge ip-asset { owner: new-owner })
        ))
    )
)
