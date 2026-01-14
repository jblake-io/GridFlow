;; title: GridFlow
;; version: 1.0.0
;; summary: Smart grid protocol for synthetic exposure to grid modernization
;; description: GridFlow provides synthetic exposure to grid modernization,
;;              energy storage infrastructure, and distributed renewable integration
;;              through tokenized grid assets and energy credit systems.

;; ============================================
;; TRAITS
;; ============================================

;; ============================================
;; TOKEN DEFINITIONS
;; ============================================

;; GridFlow Token (GFT) - Main protocol token
(define-fungible-token grid-flow-token)

;; Energy Credits - Represents renewable energy contributions
(define-fungible-token energy-credit)

;; Grid Asset NFT - Represents ownership in grid infrastructure
(define-non-fungible-token grid-asset uint)

;; ============================================
;; CONSTANTS
;; ============================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-INSUFFICIENT-BALANCE (err u1001))
(define-constant ERR-INVALID-AMOUNT (err u1002))
(define-constant ERR-ASSET-NOT-FOUND (err u1003))
(define-constant ERR-ASSET-EXISTS (err u1004))
(define-constant ERR-INVALID-ASSET-TYPE (err u1005))
(define-constant ERR-POOL-NOT-FOUND (err u1006))
(define-constant ERR-POOL-INACTIVE (err u1007))
(define-constant ERR-STAKING-LOCKED (err u1008))
(define-constant ERR-INVALID-ORACLE (err u1009))
(define-constant ERR-PRICE-EXPIRED (err u1010))
(define-constant ERR-ZERO-VALUE (err u1011))
(define-constant ERR-OVERFLOW (err u1012))

;; Asset type constants
(define-constant ASSET-TYPE-SOLAR u1)
(define-constant ASSET-TYPE-WIND u2)
(define-constant ASSET-TYPE-STORAGE u3)
(define-constant ASSET-TYPE-GRID-NODE u4)
(define-constant ASSET-TYPE-TRANSMISSION u5)

;; Protocol constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant PROTOCOL-FEE-BPS u50) ;; 0.5% fee in basis points
(define-constant MAX-SUPPLY u1000000000000000) ;; 1 billion tokens with 6 decimals
(define-constant STAKING-LOCK-BLOCKS u4320) ;; ~30 days at 10 min blocks
(define-constant PRICE-VALIDITY-BLOCKS u144) ;; ~24 hours

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Protocol state
(define-data-var protocol-paused bool false)
(define-data-var total-value-locked uint u0)
(define-data-var next-asset-id uint u1)
(define-data-var treasury-address principal CONTRACT-OWNER)
(define-data-var oracle-address principal CONTRACT-OWNER)

;; Staking pool state
(define-data-var total-staked uint u0)
(define-data-var reward-rate-per-block uint u100) ;; Rewards per block
(define-data-var last-reward-block uint u0)
(define-data-var accumulated-reward-per-token uint u0)

;; Energy metrics
(define-data-var total-energy-generated uint u0) ;; in kWh
(define-data-var total-carbon-offset uint u0) ;; in kg CO2

;; ============================================
;; DATA MAPS
;; ============================================

;; Grid asset details
(define-map grid-assets
    uint
    {
        asset-type: uint,
        capacity: uint,          ;; in kW for generation, kWh for storage
        location-hash: (buff 32),
        owner: principal,
        creation-block: uint,
        energy-produced: uint,
        is-active: bool,
        synthetic-value: uint    ;; Synthetic exposure value in micro-units
    }
)

;; User staking positions
(define-map staking-positions
    principal
    {
        staked-amount: uint,
        stake-block: uint,
        reward-debt: uint,
        pending-rewards: uint
    }
)

;; Energy pool participation
(define-map energy-pools
    uint  ;; pool-id
    {
        pool-type: uint,
        total-capacity: uint,
        current-energy: uint,
        participant-count: uint,
        reward-multiplier: uint,
        is-active: bool
    }
)

;; User pool participation
(define-map pool-participants
    { pool-id: uint, participant: principal }
    {
        contribution: uint,
        join-block: uint,
        claimed-rewards: uint
    }
)

;; Price oracle data
(define-map asset-prices
    uint  ;; asset-type
    {
        price: uint,           ;; Price in micro-units
        last-update: uint,     ;; Block height of last update
        volatility: uint       ;; Volatility index
    }
)

;; User energy credits balance tracking
(define-map user-energy-stats
    principal
    {
        total-generated: uint,
        total-consumed: uint,
        carbon-credits: uint
    }
)

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if caller is oracle
(define-private (is-oracle)
    (is-eq tx-sender (var-get oracle-address))
)

;; Calculate protocol fee
(define-private (calculate-fee (amount uint))
    (/ (* amount PROTOCOL-FEE-BPS) u10000)
)

;; Update staking rewards
(define-private (update-rewards)
    (let (
        (current-block stacks-block-height)
        (last-block (var-get last-reward-block))
        (staked (var-get total-staked))
    )
        (if (and (> current-block last-block) (> staked u0))
            (let (
                (blocks-elapsed (- current-block last-block))
                (rewards (* blocks-elapsed (var-get reward-rate-per-block)))
                (reward-per-token (/ (* rewards u1000000) staked))
            )
                (var-set accumulated-reward-per-token
                    (+ (var-get accumulated-reward-per-token) reward-per-token))
                (var-set last-reward-block current-block)
                true
            )
            false
        )
    )
)

;; Calculate pending rewards for user
(define-private (calculate-pending-rewards (user principal))
    (match (map-get? staking-positions user)
        position
        (let (
            (staked (get staked-amount position))
            (reward-debt (get reward-debt position))
            (accumulated (var-get accumulated-reward-per-token))
        )
            (/ (* staked accumulated) u1000000)
        )
        u0
    )
)

;; Validate asset type
(define-private (is-valid-asset-type (asset-type uint))
    (and (>= asset-type ASSET-TYPE-SOLAR) (<= asset-type ASSET-TYPE-TRANSMISSION))
)

;; ============================================
;; PUBLIC FUNCTIONS
;; ============================================

;; Initialize protocol (one-time setup)
(define-public (initialize)
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set last-reward-block stacks-block-height)
        (ok true)
    )
)

;; Mint GridFlow tokens (owner only)
(define-public (mint-tokens (amount uint) (recipient principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (ft-mint? grid-flow-token amount recipient)
    )
)

;; Transfer GridFlow tokens
(define-public (transfer-tokens (amount uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (not (var-get protocol-paused)) ERR-POOL-INACTIVE)
        (ft-transfer? grid-flow-token amount sender recipient)
    )
)

;; Register new grid asset
(define-public (register-grid-asset
    (asset-type uint)
    (capacity uint)
    (location-hash (buff 32))
    (synthetic-value uint))
    (let (
        (asset-id (var-get next-asset-id))
    )
        (asserts! (not (var-get protocol-paused)) ERR-POOL-INACTIVE)
        (asserts! (is-valid-asset-type asset-type) ERR-INVALID-ASSET-TYPE)
        (asserts! (> capacity u0) ERR-ZERO-VALUE)

        ;; Mint the NFT
        (try! (nft-mint? grid-asset asset-id tx-sender))

        ;; Store asset details
        (map-set grid-assets asset-id {
            asset-type: asset-type,
            capacity: capacity,
            location-hash: location-hash,
            owner: tx-sender,
            creation-block: stacks-block-height,
            energy-produced: u0,
            is-active: true,
            synthetic-value: synthetic-value
        })

        ;; Increment asset counter
        (var-set next-asset-id (+ asset-id u1))

        ;; Update TVL
        (var-set total-value-locked (+ (var-get total-value-locked) synthetic-value))

        (ok asset-id)
    )
)

;; Record energy production for an asset
(define-public (record-energy-production (asset-id uint) (energy-kwh uint))
    (let (
        (asset (unwrap! (map-get? grid-assets asset-id) ERR-ASSET-NOT-FOUND))
    )
        (asserts! (is-eq (get owner asset) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active asset) ERR-POOL-INACTIVE)
        (asserts! (> energy-kwh u0) ERR-ZERO-VALUE)

        ;; Update asset energy production
        (map-set grid-assets asset-id
            (merge asset { energy-produced: (+ (get energy-produced asset) energy-kwh) }))

        ;; Update global metrics
        (var-set total-energy-generated (+ (var-get total-energy-generated) energy-kwh))

        ;; Calculate carbon offset (approx 0.4 kg CO2 per kWh)
        (let ((carbon-offset (/ (* energy-kwh u400) u1000)))
            (var-set total-carbon-offset (+ (var-get total-carbon-offset) carbon-offset))
        )

        ;; Mint energy credits to asset owner
        (try! (ft-mint? energy-credit energy-kwh tx-sender))

        ;; Update user energy stats
        (match (map-get? user-energy-stats tx-sender)
            stats
            (map-set user-energy-stats tx-sender
                (merge stats { total-generated: (+ (get total-generated stats) energy-kwh) }))
            (map-set user-energy-stats tx-sender {
                total-generated: energy-kwh,
                total-consumed: u0,
                carbon-credits: u0
            })
        )

        (ok energy-kwh)
    )
)

;; Stake GridFlow tokens
(define-public (stake (amount uint))
    (begin
        (asserts! (not (var-get protocol-paused)) ERR-POOL-INACTIVE)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        ;; Update global rewards first
        (update-rewards)

        ;; Transfer tokens to contract
        (try! (ft-transfer? grid-flow-token amount tx-sender (as-contract tx-sender)))

        ;; Update user position
        (match (map-get? staking-positions tx-sender)
            existing-position
            (let ((pending (calculate-pending-rewards tx-sender)))
                (map-set staking-positions tx-sender {
                    staked-amount: (+ (get staked-amount existing-position) amount),
                    stake-block: stacks-block-height,
                    reward-debt: (var-get accumulated-reward-per-token),
                    pending-rewards: (+ (get pending-rewards existing-position) pending)
                })
            )
            (map-set staking-positions tx-sender {
                staked-amount: amount,
                stake-block: stacks-block-height,
                reward-debt: (var-get accumulated-reward-per-token),
                pending-rewards: u0
            })
        )

        ;; Update total staked
        (var-set total-staked (+ (var-get total-staked) amount))

        (ok amount)
    )
)

;; Unstake GridFlow tokens
(define-public (unstake (amount uint))
    (let (
        (position (unwrap! (map-get? staking-positions tx-sender) ERR-ASSET-NOT-FOUND))
    )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= amount (get staked-amount position)) ERR-INSUFFICIENT-BALANCE)
        (asserts! (>= stacks-block-height (+ (get stake-block position) STAKING-LOCK-BLOCKS)) ERR-STAKING-LOCKED)

        ;; Update rewards
        (update-rewards)

        ;; Calculate and store pending rewards
        (let ((pending (calculate-pending-rewards tx-sender)))
            (map-set staking-positions tx-sender {
                staked-amount: (- (get staked-amount position) amount),
                stake-block: (get stake-block position),
                reward-debt: (var-get accumulated-reward-per-token),
                pending-rewards: (+ (get pending-rewards position) pending)
            })
        )

        ;; Transfer tokens back
        (try! (as-contract (ft-transfer? grid-flow-token amount tx-sender (get owner (unwrap! (map-get? grid-assets u1) ERR-ASSET-NOT-FOUND)))))

        ;; Update total staked
        (var-set total-staked (- (var-get total-staked) amount))

        (ok amount)
    )
)

;; Claim staking rewards
(define-public (claim-rewards)
    (let (
        (position (unwrap! (map-get? staking-positions tx-sender) ERR-ASSET-NOT-FOUND))
    )
        ;; Update rewards
        (update-rewards)

        (let (
            (pending (calculate-pending-rewards tx-sender))
            (total-rewards (+ pending (get pending-rewards position)))
        )
            (asserts! (> total-rewards u0) ERR-ZERO-VALUE)

            ;; Reset pending rewards
            (map-set staking-positions tx-sender
                (merge position {
                    pending-rewards: u0,
                    reward-debt: (var-get accumulated-reward-per-token)
                }))

            ;; Mint reward tokens
            (try! (ft-mint? grid-flow-token total-rewards tx-sender))

            (ok total-rewards)
        )
    )
)

;; Create energy pool
(define-public (create-energy-pool (pool-id uint) (pool-type uint) (total-capacity uint) (reward-multiplier uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? energy-pools pool-id)) ERR-ASSET-EXISTS)

        (map-set energy-pools pool-id {
            pool-type: pool-type,
            total-capacity: total-capacity,
            current-energy: u0,
            participant-count: u0,
            reward-multiplier: reward-multiplier,
            is-active: true
        })

        (ok pool-id)
    )
)

;; Join energy pool
(define-public (join-energy-pool (pool-id uint) (contribution uint))
    (let (
        (pool (unwrap! (map-get? energy-pools pool-id) ERR-POOL-NOT-FOUND))
    )
        (asserts! (get is-active pool) ERR-POOL-INACTIVE)
        (asserts! (> contribution u0) ERR-ZERO-VALUE)
        (asserts! (<= (+ (get current-energy pool) contribution) (get total-capacity pool)) ERR-OVERFLOW)

        ;; Burn energy credits as contribution
        (try! (ft-burn? energy-credit contribution tx-sender))

        ;; Update pool state
        (map-set energy-pools pool-id
            (merge pool {
                current-energy: (+ (get current-energy pool) contribution),
                participant-count: (+ (get participant-count pool) u1)
            }))

        ;; Record participation
        (map-set pool-participants { pool-id: pool-id, participant: tx-sender } {
            contribution: contribution,
            join-block: stacks-block-height,
            claimed-rewards: u0
        })

        (ok true)
    )
)

;; Update oracle price
(define-public (update-price (asset-type uint) (price uint) (volatility uint))
    (begin
        (asserts! (is-oracle) ERR-INVALID-ORACLE)
        (asserts! (is-valid-asset-type asset-type) ERR-INVALID-ASSET-TYPE)
        (asserts! (> price u0) ERR-ZERO-VALUE)

        (map-set asset-prices asset-type {
            price: price,
            last-update: stacks-block-height,
            volatility: volatility
        })

        (ok true)
    )
)

;; Transfer grid asset NFT
(define-public (transfer-grid-asset (asset-id uint) (recipient principal))
    (let (
        (asset (unwrap! (map-get? grid-assets asset-id) ERR-ASSET-NOT-FOUND))
    )
        (asserts! (is-eq (get owner asset) tx-sender) ERR-NOT-AUTHORIZED)

        ;; Transfer NFT
        (try! (nft-transfer? grid-asset asset-id tx-sender recipient))

        ;; Update asset owner
        (map-set grid-assets asset-id (merge asset { owner: recipient }))

        (ok true)
    )
)

;; ============================================
;; ADMIN FUNCTIONS
;; ============================================

;; Pause/unpause protocol
(define-public (set-protocol-paused (paused bool))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set protocol-paused paused)
        (ok paused)
    )
)

;; Update treasury address
(define-public (set-treasury (new-treasury principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set treasury-address new-treasury)
        (ok new-treasury)
    )
)

;; Update oracle address
(define-public (set-oracle (new-oracle principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set oracle-address new-oracle)
        (ok new-oracle)
    )
)

;; Update reward rate
(define-public (set-reward-rate (new-rate uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (update-rewards)
        (var-set reward-rate-per-block new-rate)
        (ok new-rate)
    )
)

;; Deactivate grid asset
(define-public (deactivate-asset (asset-id uint))
    (let (
        (asset (unwrap! (map-get? grid-assets asset-id) ERR-ASSET-NOT-FOUND))
    )
        (asserts! (or (is-contract-owner) (is-eq (get owner asset) tx-sender)) ERR-NOT-AUTHORIZED)

        (map-set grid-assets asset-id (merge asset { is-active: false }))

        ;; Update TVL
        (var-set total-value-locked (- (var-get total-value-locked) (get synthetic-value asset)))

        (ok true)
    )
)

;; ============================================
;; READ-ONLY FUNCTIONS
;; ============================================

;; Get GridFlow token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance grid-flow-token account))
)

;; Get energy credit balance
(define-read-only (get-energy-balance (account principal))
    (ok (ft-get-balance energy-credit account))
)

;; Get grid asset details
(define-read-only (get-grid-asset (asset-id uint))
    (map-get? grid-assets asset-id)
)

;; Get grid asset owner
(define-read-only (get-asset-owner (asset-id uint))
    (nft-get-owner? grid-asset asset-id)
)

;; Get staking position
(define-read-only (get-staking-position (user principal))
    (map-get? staking-positions user)
)

;; Get energy pool details
(define-read-only (get-energy-pool (pool-id uint))
    (map-get? energy-pools pool-id)
)

;; Get pool participation
(define-read-only (get-pool-participation (pool-id uint) (participant principal))
    (map-get? pool-participants { pool-id: pool-id, participant: participant })
)

;; Get asset price
(define-read-only (get-asset-price (asset-type uint))
    (map-get? asset-prices asset-type)
)

;; Get user energy stats
(define-read-only (get-user-energy-stats (user principal))
    (map-get? user-energy-stats user)
)

;; Get protocol stats
(define-read-only (get-protocol-stats)
    {
        total-value-locked: (var-get total-value-locked),
        total-staked: (var-get total-staked),
        total-energy-generated: (var-get total-energy-generated),
        total-carbon-offset: (var-get total-carbon-offset),
        next-asset-id: (var-get next-asset-id),
        protocol-paused: (var-get protocol-paused)
    }
)

;; Get token supply info
(define-read-only (get-token-supply)
    {
        gft-supply: (ft-get-supply grid-flow-token),
        energy-credit-supply: (ft-get-supply energy-credit),
        max-supply: MAX-SUPPLY
    }
)

;; Check if price is valid (not expired)
(define-read-only (is-price-valid (asset-type uint))
    (match (map-get? asset-prices asset-type)
        price-data
        (< (- stacks-block-height (get last-update price-data)) PRICE-VALIDITY-BLOCKS)
        false
    )
)

;; Calculate synthetic exposure value for an asset
(define-read-only (calculate-synthetic-exposure (asset-id uint))
    (match (map-get? grid-assets asset-id)
        asset
        (match (map-get? asset-prices (get asset-type asset))
            price-data
            (some (* (get capacity asset) (get price price-data)))
            none
        )
        none
    )
)

;; Get pending rewards preview
(define-read-only (get-pending-rewards (user principal))
    (match (map-get? staking-positions user)
        position
        (let (
            (staked (get staked-amount position))
            (accumulated (var-get accumulated-reward-per-token))
            (calculated (/ (* staked accumulated) u1000000))
        )
            (ok (+ calculated (get pending-rewards position)))
        )
        (ok u0)
    )
)
