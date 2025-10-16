;; TextDAO Governance Token Contract (TEXT)
;; Implements fungible token for DAO governance and rewards

;; TextDAO Governance Token - Simplified implementation

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u2001))
(define-constant ERR-INSUFFICIENT-BALANCE (err u2002))
(define-constant ERR-INVALID-AMOUNT (err u2003))
(define-constant ERR-TRANSFER-FAILED (err u2004))
(define-constant ERR-MINT-FAILED (err u2005))
(define-constant ERR-BURN-FAILED (err u2006))
(define-constant ERR-ALREADY-STAKED (err u2007))
(define-constant ERR-NOT-STAKED (err u2008))
(define-constant ERR-STAKING-PERIOD-NOT-ENDED (err u2009))
(define-constant ERR-INVALID-RECIPIENT (err u2010))

;; Token constants
(define-constant TOKEN-NAME "TextDAO Token")
(define-constant TOKEN-SYMBOL "TEXT")
(define-constant TOKEN-DECIMALS u6)
(define-constant TOKEN-URI u"https://textdao.org/token-metadata.json")

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant INITIAL-SUPPLY u1000000000000) ;; 1 million tokens with 6 decimals
(define-constant MAX-SUPPLY u10000000000000) ;; 10 million tokens max supply
(define-constant MIN-STAKE-AMOUNT u1000000) ;; Minimum 1 TOKEN to stake
(define-constant STAKING-REWARD-RATE u5) ;; 5% annual reward rate
(define-constant BLOCKS-PER-YEAR u52560) ;; Approximate blocks per year
(define-constant MIN-STAKING-PERIOD u8760) ;; Minimum staking period (1 week in blocks)

;; Data variables
(define-data-var total-supply uint u0)
(define-data-var total-staked uint u0)
(define-data-var staking-enabled bool true)
(define-data-var minting-enabled bool true)

;; Maps
(define-map balances principal uint)
(define-map allowances { owner: principal, spender: principal } uint)

;; Staking maps
(define-map staking-data
  principal
  {
    staked-amount: uint,
    stake-start-block: uint,
    last-reward-claim: uint,
    total-rewards-earned: uint
  }
)

(define-map governance-votes
  { proposal-id: uint, voter: principal }
  {
    vote-power: uint,
    vote-choice: bool,
    timestamp: uint
  }
)

(define-map user-stats
  principal
  {
    total-minted: uint,
    total-burned: uint,
    total-transferred: uint,
    governance-participation: uint,
    reputation-score: uint
  }
)

;; Private functions
(define-private (get-balance-or-default (account principal))
  (default-to u0 (map-get? balances account))
)

(define-private (set-balance (account principal) (amount uint))
  (map-set balances account amount)
)

(define-private (calculate-staking-reward (staker principal))
  (match (map-get? staking-data staker)
    staking-info
    (let (
      (staked-amount (get staked-amount staking-info))
      (blocks-staked (- stacks-block-height (get last-reward-claim staking-info)))
      (annual-reward (* staked-amount STAKING-REWARD-RATE))
      (reward-per-block (/ annual-reward BLOCKS-PER-YEAR))
    )
      (* reward-per-block blocks-staked)
    )
    u0
  )
)

(define-private (update-user-stats (user principal) (stat-type (string-ascii 20)) (amount uint))
  (let (
    (current-stats (default-to
      { total-minted: u0, total-burned: u0, total-transferred: u0, governance-participation: u0, reputation-score: u1 }
      (map-get? user-stats user)
    ))
  )
    (if (is-eq stat-type "mint")
      (map-set user-stats user (merge current-stats { total-minted: (+ (get total-minted current-stats) amount) }))
      (if (is-eq stat-type "burn")
        (map-set user-stats user (merge current-stats { total-burned: (+ (get total-burned current-stats) amount) }))
        (if (is-eq stat-type "transfer")
          (map-set user-stats user (merge current-stats { total-transferred: (+ (get total-transferred current-stats) amount) }))
          (if (is-eq stat-type "vote")
            (map-set user-stats user (merge current-stats { governance-participation: (+ (get governance-participation current-stats) u1) }))
            false
          )
        )
      )
    )
  )
)

;; SIP-010 Standard Functions

;; Get token name
(define-read-only (get-name)
  (ok TOKEN-NAME)
)

;; Get token symbol
(define-read-only (get-symbol)
  (ok TOKEN-SYMBOL)
)

;; Get token decimals
(define-read-only (get-decimals)
  (ok TOKEN-DECIMALS)
)

;; Get total supply
(define-read-only (get-total-supply)
  (ok (var-get total-supply))
)

;; Get token URI
(define-read-only (get-token-uri)
  (ok (some TOKEN-URI))
)

;; Get balance of account
(define-read-only (get-balance (account principal))
  (ok (get-balance-or-default account))
)

;; Transfer tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    ;; Validate inputs
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq sender recipient)) ERR-INVALID-RECIPIENT)
    
    ;; Check sender balance
    (let (
      (sender-balance (get-balance-or-default sender))
      (recipient-balance (get-balance-or-default recipient))
    )
      (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-BALANCE)
      
      ;; Update balances
      (set-balance sender (- sender-balance amount))
      (set-balance recipient (+ recipient-balance amount))
      
      ;; Update stats
      (update-user-stats sender "transfer" amount)
      
      ;; Print transfer event
      (print {
        event: "transfer",
        sender: sender,
        recipient: recipient,
        amount: amount,
        memo: memo
      })
      
      (ok true)
    )
  )
)

;; Mint tokens (only contract owner or authorized minters)
(define-public (mint (amount uint) (recipient principal))
  (begin
    ;; Only contract owner can mint for now
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (var-get minting-enabled) ERR-MINT-FAILED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    (let (
      (new-supply (+ (var-get total-supply) amount))
      (recipient-balance (get-balance-or-default recipient))
    )
      ;; Check max supply
      (asserts! (<= new-supply MAX-SUPPLY) ERR-MINT-FAILED)
      
      ;; Update balances and supply
      (set-balance recipient (+ recipient-balance amount))
      (var-set total-supply new-supply)
      
      ;; Update stats
      (update-user-stats recipient "mint" amount)
      
      ;; Print mint event
      (print {
        event: "mint",
        recipient: recipient,
        amount: amount,
        new-supply: new-supply
      })
      
      (ok true)
    )
  )
)

;; Burn tokens
(define-public (burn (amount uint) (sender principal))
  (begin
    (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    (let (
      (sender-balance (get-balance-or-default sender))
      (new-supply (- (var-get total-supply) amount))
    )
      (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-BALANCE)
      
      ;; Update balance and supply
      (set-balance sender (- sender-balance amount))
      (var-set total-supply new-supply)
      
      ;; Update stats
      (update-user-stats sender "burn" amount)
      
      ;; Print burn event
      (print {
        event: "burn",
        sender: sender,
        amount: amount,
        new-supply: new-supply
      })
      
      (ok true)
    )
  )
)

;; Governance and Staking Functions

;; Stake tokens for governance rights
(define-public (stake-tokens (amount uint))
  (let (
    (staker tx-sender)
    (current-balance (get-balance-or-default staker))
    (existing-stake (map-get? staking-data staker))
  )
    ;; Validate inputs
    (asserts! (var-get staking-enabled) ERR-NOT-AUTHORIZED)
    (asserts! (>= amount MIN-STAKE-AMOUNT) ERR-INVALID-AMOUNT)
    (asserts! (>= current-balance amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (is-none existing-stake) ERR-ALREADY-STAKED)
    
    ;; Update balances
    (set-balance staker (- current-balance amount))
    (var-set total-staked (+ (var-get total-staked) amount))
    
    ;; Create staking record
    (map-set staking-data staker {
      staked-amount: amount,
      stake-start-block: stacks-block-height,
      last-reward-claim: stacks-block-height,
      total-rewards-earned: u0
    })
    
    ;; Print stake event
    (print {
      event: "stake",
      staker: staker,
      amount: amount,
      block-height: stacks-block-height
    })
    
    (ok true)
  )
)

;; Unstake tokens
(define-public (unstake-tokens)
  (let (
    (staker tx-sender)
    (staking-info (unwrap! (map-get? staking-data staker) ERR-NOT-STAKED))
    (staked-amount (get staked-amount staking-info))
    (stake-start (get stake-start-block staking-info))
    (current-balance (get-balance-or-default staker))
  )
    ;; Check minimum staking period
    (asserts! (>= (- stacks-block-height stake-start) MIN-STAKING-PERIOD) ERR-STAKING-PERIOD-NOT-ENDED)
    
    ;; Calculate and claim rewards first
    (let (
      (rewards (calculate-staking-reward staker))
    )
      ;; Update balances
      (set-balance staker (+ current-balance staked-amount rewards))
      (var-set total-staked (- (var-get total-staked) staked-amount))
      
      ;; Update total supply with rewards
      (var-set total-supply (+ (var-get total-supply) rewards))
      
      ;; Remove staking record
      (map-delete staking-data staker)
      
      ;; Print unstake event
      (print {
        event: "unstake",
        staker: staker,
        staked-amount: staked-amount,
        rewards: rewards,
        total-returned: (+ staked-amount rewards)
      })
      
      (ok (+ staked-amount rewards))
    )
  )
)

;; Claim staking rewards without unstaking
(define-public (claim-staking-rewards)
  (let (
    (staker tx-sender)
    (staking-info (unwrap! (map-get? staking-data staker) ERR-NOT-STAKED))
    (rewards (calculate-staking-reward staker))
    (current-balance (get-balance-or-default staker))
  )
    ;; Only claim if rewards > 0
    (asserts! (> rewards u0) ERR-INVALID-AMOUNT)
    
    ;; Update balance and supply
    (set-balance staker (+ current-balance rewards))
    (var-set total-supply (+ (var-get total-supply) rewards))
    
    ;; Update staking record
    (map-set staking-data staker
      (merge staking-info {
        last-reward-claim: stacks-block-height,
        total-rewards-earned: (+ (get total-rewards-earned staking-info) rewards)
      })
    )
    
    ;; Print claim event
    (print {
      event: "claim-rewards",
      staker: staker,
      rewards: rewards
    })
    
    (ok rewards)
  )
)

;; Vote on governance proposals
(define-public (vote-on-proposal (proposal-id uint) (vote-choice bool))
  (let (
    (voter tx-sender)
    (staking-info (unwrap! (map-get? staking-data voter) ERR-NOT-STAKED))
    (vote-power (get staked-amount staking-info))
  )
    ;; Record vote
    (map-set governance-votes
      { proposal-id: proposal-id, voter: voter }
      {
        vote-power: vote-power,
        vote-choice: vote-choice,
        timestamp: stacks-block-height
      }
    )
    
    ;; Update stats
    (update-user-stats voter "vote" u0)
    
    ;; Print vote event
    (print {
      event: "vote",
      proposal-id: proposal-id,
      voter: voter,
      vote-power: vote-power,
      vote-choice: vote-choice
    })
    
    (ok true)
  )
)

;; Read-only functions

;; Get staking information
(define-read-only (get-staking-info (staker principal))
  (map-get? staking-data staker)
)

;; Get pending staking rewards
(define-read-only (get-pending-rewards (staker principal))
  (calculate-staking-reward staker)
)

;; Get vote information
(define-read-only (get-vote-info (proposal-id uint) (voter principal))
  (map-get? governance-votes { proposal-id: proposal-id, voter: voter })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats user)
)

;; Get total staked amount
(define-read-only (get-total-staked)
  (var-get total-staked)
)

;; Get token contract info
(define-read-only (get-contract-info)
  {
    total-supply: (var-get total-supply),
    total-staked: (var-get total-staked),
    max-supply: MAX-SUPPLY,
    staking-enabled: (var-get staking-enabled),
    minting-enabled: (var-get minting-enabled),
    min-stake-amount: MIN-STAKE-AMOUNT,
    staking-reward-rate: STAKING-REWARD-RATE
  }
)

;; Administrative functions (contract owner only)

;; Toggle staking
(define-public (toggle-staking)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set staking-enabled (not (var-get staking-enabled)))
    (ok (var-get staking-enabled))
  )
)

;; Toggle minting
(define-public (toggle-minting)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set minting-enabled (not (var-get minting-enabled)))
    (ok (var-get minting-enabled))
  )
)

;; Initialize contract with initial supply
(define-private (initialize)
  (begin
    (set-balance CONTRACT-OWNER INITIAL-SUPPLY)
    (var-set total-supply INITIAL-SUPPLY)
  )
)

;; Initialize the contract
(initialize)

;; title: governance-token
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

