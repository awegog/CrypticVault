;; CrypticVault Smart Contract
;; Encrypted chambers where cipher masters decode mysterious sequences and unlock precious STX treasures

;; ===========================================
;; VAULT CONSTANTS
;; ===========================================

(define-constant supreme-keeper tx-sender)
(define-constant err-keeper-only (err u100))
(define-constant err-chamber-not-found (err u101))
(define-constant err-already-decoded (err u102))
(define-constant err-chamber-expired (err u103))
(define-constant err-insufficient-cipher (err u104))
(define-constant err-chamber-not-locked (err u105))
(define-constant err-invalid-chamber (err u106))
(define-constant err-no-bounty-to-unlock (err u107))
;; Constants for additional vault errors
(define-constant err-invalid-encryption (err u400))
(define-constant err-invalid-key (err u401))
(define-constant err-invalid-lock-time (err u402))
(define-constant err-empty-key (err u403))
(define-constant err-already-locked (err u404))
(define-constant err-key-already-verified (err u405))
(define-constant err-invalid-cipher-cost (err u406))
(define-constant err-insufficient-vault-treasury (err u407))

;; ===========================================
;; CRYPTICVAULT VARIABLES
;; ===========================================

(define-data-var next-chamber-id uint u1)
(define-data-var cipher-cost uint u1000000) ;; 1 STX cipher cost in microSTX
(define-data-var vault-treasury uint u0)

;; ===========================================
;; CRYPTICVAULT MAPS
;; ===========================================

(define-map secret-chambers 
  { chamber-id: uint }
  {
    encryption-sequence: (string-ascii 200),
    master-key: (string-ascii 100),
    chamber-architect: principal,
    seal-block: uint,
    unlock-block: uint,
    bounty-reserve: uint,
    active-decoders: uint,
    successful-crackers: uint,
    is-locked: bool,
    is-opened: bool
  }
)

(define-map decoder-keys
  { chamber-id: uint, decoder: principal }
  { 
    key-sequence: (string-ascii 100),
    decoded-at: uint,
    is-successful: (optional bool),
    bounty-unlocked: bool
  }
)

(define-map vault-masters
  { chamber-id: uint }
  { 
    crackers: (list 100 principal),
    bounty-per-cracker: uint
  }
)

(define-map cipher-decoders
  { decoder: principal }
  {
    chambers-attempted: uint,
    chambers-cracked: uint,
    total-bounty: uint,
    crack-sequence: uint,
    elite-sequence: uint
  }
)

;; ===========================================
;; CRYPTICVAULT READ-ONLY FUNCTIONS
;; ===========================================

(define-read-only (get-secret-chamber (chamber-id uint))
  (map-get? secret-chambers { chamber-id: chamber-id })
)

(define-read-only (get-chamber-manifest (chamber-id uint))
  (match (get-secret-chamber chamber-id)
    chamber-data (some {
      encryption-sequence: (get encryption-sequence chamber-data),
      chamber-architect: (get chamber-architect chamber-data),
      unlock-block: (get unlock-block chamber-data),
      bounty-reserve: (get bounty-reserve chamber-data),
      active-decoders: (get active-decoders chamber-data),
      is-locked: (get is-locked chamber-data)
    })
    none
  )
)

(define-read-only (get-decoder-key (chamber-id uint) (decoder principal))
  (map-get? decoder-keys { chamber-id: chamber-id, decoder: decoder })
)

(define-read-only (get-vault-masters (chamber-id uint))
  (map-get? vault-masters { chamber-id: chamber-id })
)

(define-read-only (get-cipher-decoder (decoder principal))
  (default-to 
    { chambers-attempted: u0, chambers-cracked: u0, total-bounty: u0, crack-sequence: u0, elite-sequence: u0 }
    (map-get? cipher-decoders { decoder: decoder })
  )
)

(define-read-only (get-current-chamber-id)
  (- (var-get next-chamber-id) u1)
)

(define-read-only (get-next-chamber-id)
  (var-get next-chamber-id)
)

(define-read-only (get-cipher-cost)
  (var-get cipher-cost)
)

(define-read-only (get-vault-treasury)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (is-chamber-active (chamber-id uint))
  (match (get-secret-chamber chamber-id)
    chamber-data (and 
      (>= block-height (get seal-block chamber-data))
      (< block-height (get unlock-block chamber-data))
      (not (get is-locked chamber-data))
    )
    false
  )
)

(define-read-only (can-unlock-bounty (chamber-id uint) (decoder principal))
  (match (get-decoder-key chamber-id decoder)
    key-data (and
      (is-some (get is-successful key-data))
      (is-eq (unwrap-panic (get is-successful key-data)) true)
      (not (get bounty-unlocked key-data))
    )
    false
  )
)

;; ===========================================
;; CRYPTICVAULT PRIVATE FUNCTIONS
;; ===========================================

(define-private (update-cipher-decoder (decoder principal) (successful bool) (bounty uint))
  (let ((current-record (get-cipher-decoder decoder)))
    (let ((new-sequence (if successful (+ (get crack-sequence current-record) u1) u0)))
      (map-set cipher-decoders
        { decoder: decoder }
        {
          chambers-attempted: (+ (get chambers-attempted current-record) u1),
          chambers-cracked: (if successful (+ (get chambers-cracked current-record) u1) (get chambers-cracked current-record)),
          total-bounty: (+ (get total-bounty current-record) bounty),
          crack-sequence: new-sequence,
          elite-sequence: (if (> new-sequence (get elite-sequence current-record)) 
                         new-sequence 
                         (get elite-sequence current-record))
        }
      )
    )
  )
)

(define-private (calculate-vault-masters (chamber-id uint))
  (match (get-secret-chamber chamber-id)
    chamber-data (begin
      (map-set secret-chambers
        { chamber-id: chamber-id }
        (merge chamber-data { is-opened: true })
      )
      true
    )
    false
  )
)

(define-private (key-matches (key1 (string-ascii 100)) (key2 (string-ascii 100)))
  (is-eq key1 key2)
)

;; ===========================================
;; CRYPTICVAULT PUBLIC FUNCTIONS
;; ===========================================

(define-public (construct-secret-chamber (encryption-sequence (string-ascii 200)) (master-key (string-ascii 100)) (lock-duration-blocks uint))
  (let ((chamber-id (var-get next-chamber-id)))
    (asserts! (> lock-duration-blocks u0) err-invalid-lock-time)
    (asserts! (> (len encryption-sequence) u0) err-invalid-encryption)
    (asserts! (> (len master-key) u0) err-invalid-key)
    
    ;; Chamber architect pays initial cipher
    (try! (stx-transfer? (var-get cipher-cost) tx-sender (as-contract tx-sender)))
    
    ;; Construct the secret chamber
    (map-set secret-chambers
      { chamber-id: chamber-id }
      {
        encryption-sequence: encryption-sequence,
        master-key: master-key,
        chamber-architect: tx-sender,
        seal-block: block-height,
        unlock-block: (+ block-height lock-duration-blocks),
        bounty-reserve: (var-get cipher-cost),
        active-decoders: u0,
        successful-crackers: u0,
        is-locked: false,
        is-opened: false
      }
    )
    
    ;; Increment chamber counter
    (var-set next-chamber-id (+ chamber-id u1))
    
    (ok chamber-id)
  )
)

(define-public (attempt-chamber-decode (chamber-id uint) (key-sequence (string-ascii 100)))
  (let ((chamber-data (unwrap! (get-secret-chamber chamber-id) err-chamber-not-found)))
    ;; Validate chamber is active
    (asserts! (is-chamber-active chamber-id) err-chamber-expired)
    (asserts! (is-none (get-decoder-key chamber-id tx-sender)) err-already-decoded)
    (asserts! (> (len key-sequence) u0) err-empty-key)
    
    ;; Decoder pays cipher cost
    (try! (stx-transfer? (var-get cipher-cost) tx-sender (as-contract tx-sender)))
    
    ;; Update chamber bounty reserve and decoder count
    (map-set secret-chambers
      { chamber-id: chamber-id }
      (merge chamber-data { 
        bounty-reserve: (+ (get bounty-reserve chamber-data) (var-get cipher-cost)),
        active-decoders: (+ (get active-decoders chamber-data) u1)
      })
    )
    
    ;; Record decoder's key
    (map-set decoder-keys
      { chamber-id: chamber-id, decoder: tx-sender }
      { 
        key-sequence: key-sequence, 
        decoded-at: block-height,
        is-successful: none,
        bounty-unlocked: false
      }
    )
    
    (ok true)
  )
)

(define-public (lock-secret-chamber (chamber-id uint))
  (let ((chamber-data (unwrap! (get-secret-chamber chamber-id) err-chamber-not-found)))
    (asserts! (>= block-height (get unlock-block chamber-data)) err-chamber-not-locked)
    (asserts! (not (get is-locked chamber-data)) err-chamber-expired)
    
    ;; Mark secret chamber as locked
    (map-set secret-chambers
      { chamber-id: chamber-id }
      (merge chamber-data { is-locked: true })
    )
    
    ;; Calculate vault masters
    (calculate-vault-masters chamber-id)
    
    (ok true)
  )
)

(define-public (open-secret-chamber (chamber-id uint))
  (let ((chamber-data (unwrap! (get-secret-chamber chamber-id) err-chamber-not-found)))
    (asserts! (get is-locked chamber-data) err-chamber-not-locked)
    (asserts! (not (get is-opened chamber-data)) err-already-locked)
    
    (map-set secret-chambers
      { chamber-id: chamber-id }
      (merge chamber-data { is-opened: true })
    )
    
    (ok true)
  )
)

(define-public (verify-decoder-key (chamber-id uint) (decoder principal))
  (let (
    (chamber-data (unwrap! (get-secret-chamber chamber-id) err-chamber-not-found))
    (key-data (unwrap! (get-decoder-key chamber-id decoder) err-chamber-not-found))
  )
    (asserts! (get is-locked chamber-data) err-chamber-not-locked)
    (asserts! (is-none (get is-successful key-data)) err-key-already-verified)
    
    ;; Verify if key is successful
    (let ((is-successful (key-matches (get key-sequence key-data) (get master-key chamber-data))))
      ;; Update key record with success status
      (map-set decoder-keys
        { chamber-id: chamber-id, decoder: decoder }
        (merge key-data { is-successful: (some is-successful) })
      )
      
      ;; Update cipher decoder record
      (update-cipher-decoder decoder is-successful u0)
      
      (ok is-successful)
    )
  )
)

(define-public (unlock-chamber-bounty (chamber-id uint))
  (let (
    (chamber-data (unwrap! (get-secret-chamber chamber-id) err-chamber-not-found))
    (key-data (unwrap! (get-decoder-key chamber-id tx-sender) err-chamber-not-found))
  )
    (asserts! (get is-opened chamber-data) err-chamber-not-locked)
    (asserts! (can-unlock-bounty chamber-id tx-sender) err-no-bounty-to-unlock)
    
    ;; Calculate bounty amount
    (let (
      (total-bounty (get bounty-reserve chamber-data))
      (decoders (get active-decoders chamber-data))
      (bounty-amount (if (> decoders u0) (/ total-bounty u2) u0))
    )
      
      ;; Transfer bounty to successful cracker
      (try! (as-contract (stx-transfer? bounty-amount tx-sender tx-sender)))
      
      ;; Mark bounty as unlocked
      (map-set decoder-keys
        { chamber-id: chamber-id, decoder: tx-sender }
        (merge key-data { bounty-unlocked: true })
      )
      
      ;; Update cipher decoder record with bounty
      (let ((current-record (get-cipher-decoder tx-sender)))
        (map-set cipher-decoders
          { decoder: tx-sender }
          (merge current-record { 
            total-bounty: (+ (get total-bounty current-record) bounty-amount) 
          })
        )
      )
      
      (ok bounty-amount)
    )
  )
)

;; ===========================================
;; CRYPTICVAULT KEEPER FUNCTIONS
;; ===========================================

(define-public (set-vault-cipher-cost (new-cost uint))
  (begin
    (asserts! (is-eq tx-sender supreme-keeper) err-keeper-only)
    (asserts! (> new-cost u0) err-invalid-cipher-cost)
    (var-set cipher-cost new-cost)
    (ok true)
  )
)

(define-public (emergency-lock-chamber (chamber-id uint))
  (begin
    (asserts! (is-eq tx-sender supreme-keeper) err-keeper-only)
    (asserts! (> chamber-id u0) err-invalid-chamber)
    (asserts! (< chamber-id (var-get next-chamber-id)) err-chamber-not-found)
    (let ((chamber-data (unwrap! (get-secret-chamber chamber-id) err-chamber-not-found)))
      (begin
        (map-set secret-chambers
          { chamber-id: chamber-id }
          (merge chamber-data { is-locked: true, is-opened: true })
        )
        (ok true)
      )
    )
  )
)

(define-public (withdraw-vault-treasury (amount uint))
  (begin
    (asserts! (is-eq tx-sender supreme-keeper) err-keeper-only)
    (let ((current-treasury (stx-get-balance (as-contract tx-sender))))
      (asserts! (<= amount current-treasury) err-insufficient-vault-treasury)
      (try! (as-contract (stx-transfer? amount tx-sender supreme-keeper)))
      (ok amount)
    )
  )
)