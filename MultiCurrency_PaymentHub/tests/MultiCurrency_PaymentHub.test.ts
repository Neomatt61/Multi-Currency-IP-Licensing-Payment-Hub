;; Test file for Multi-Currency IP Licensing Payment Hub

;; Test constants
(define-constant deployer tx-sender)
(define-constant user1 'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5)
(define-constant user2 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
(define-constant user3 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)

;; Test 1: Set exchange rates
(define-public (test-set-exchange-rates)
    (begin
        (print "Test 1: Setting exchange rates")
        (try! (contract-call? .ip-licensing-hub set-exchange-rate "USD" u1000000 u1000000))
        (try! (contract-call? .ip-licensing-hub set-exchange-rate "EUR" u1100000 u1000000))
        (try! (contract-call? .ip-licensing-hub set-exchange-rate "GBP" u1250000 u1000000))
        (try! (contract-call? .ip-licensing-hub set-exchange-rate "STX" u1000000 u1000000))
        (ok true)
    )
)

;; Test 2: Register IP assets
(define-public (test-register-ip-asset)
    (begin
        (print "Test 2: Registering IP asset")
        (contract-call? .ip-licensing-hub register-ip-asset
            u"Revolutionary AI Algorithm"
            u"An innovative machine learning algorithm for natural language processing"
            "patent"
            "software"
            "US"
            "US123456789"
            u1000000
        )
    )
)

;; Test 3: Add revenue splits
(define-public (test-add-revenue-split)
    (begin
        (print "Test 3: Adding revenue splits")
        ;; Add co-owner with 30% split
        (try! (contract-call? .ip-licensing-hub add-revenue-split u1 user2 u3000))
        ;; Add another beneficiary with 20% split
        (try! (contract-call? .ip-licensing-hub add-revenue-split u1 user3 u2000))
        (ok true)
    )
)

;; Test 4: Create license agreement
(define-public (test-create-license)
    (begin
        (print "Test 4: Creating license agreement")
        (contract-call? .ip-licensing-hub create-license
            u1                              ;; ip-id
            user2                           ;; licensee
            "non-exclusive"                 ;; license-type
            u50000                          ;; payment-amount
            "USD"                           ;; currency
            "monthly"                       ;; payment-frequency
            u1000000                        ;; start-time
            u31536000                       ;; duration (1 year in seconds)
        )
    )
)

;; Test 5: Deposit funds
(define-public (test-deposit-funds)
    (begin
        (print "Test 5: Depositing funds")
        (try! (contract-call? .ip-licensing-hub deposit-funds "USD" u100000))
        (ok true)
    )
)

;; Test 6: Make payment
(define-public (test-make-payment)
    (begin
        (print "Test 6: Making license payment")
        (contract-call? .ip-licensing-hub make-payment u1 u1500000)
    )
)

;; Test 7: Check balances
(define-public (test-check-balances)
    (begin
        (print "Test 7: Checking user balances")
        (let
            (
                (balance (contract-call? .ip-licensing-hub get-user-balance tx-sender "USD"))
            )
            (print { user-balance: balance })
            (ok true)
        )
    )
)

;; Test 8: Withdraw funds
(define-public (test-withdraw-funds)
    (begin
        (print "Test 8: Withdrawing funds")
        (contract-call? .ip-licensing-hub withdraw-funds "USD" u10000)
    )
)

;; Test 9: Cancel license
(define-public (test-cancel-license)
    (begin
        (print "Test 9: Canceling license")
        (contract-call? .ip-licensing-hub cancel-license u1)
    )
)

;; Test 10: Transfer IP ownership
(define-public (test-transfer-ownership)
    (begin
        (print "Test 10: Transferring IP ownership")
        (contract-call? .ip-licensing-hub transfer-ip-ownership u1 user2)
    )
)

;; Test 11: Deactivate IP asset
(define-public (test-deactivate-ip)
    (begin
        (print "Test 11: Deactivating IP asset")
        (contract-call? .ip-licensing-hub deactivate-ip-asset u1)
    )
)

;; Run all tests
(define-public (run-all-tests)
    (begin
        (print "========================================")
        (print "Running Multi-Currency IP Licensing Hub Tests")
        (print "========================================")
        
        (try! (test-set-exchange-rates))
        (try! (test-register-ip-asset))
        (try! (test-add-revenue-split))
        (try! (test-create-license))
        (try! (test-deposit-funds))
        
        (print "========================================")
        (print "All tests completed!")
        (print "========================================")
        (ok true)
    )
)
