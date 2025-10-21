;; Authentic Self Version Control System
;; Maintains branches of personality across different social platforms
;; Tracks consistency and authenticity of digital identity presentation

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_INVALID_PERSONALITY_ID (err u201))
(define-constant ERR_PERSONALITY_NOT_FOUND (err u202))
(define-constant ERR_INVALID_PLATFORM (err u203))
(define-constant ERR_BRANCH_ALREADY_EXISTS (err u204))
(define-constant ERR_BRANCH_NOT_FOUND (err u205))
(define-constant ERR_MERGE_CONFLICT (err u206))
(define-constant ERR_INVALID_CONSISTENCY_SCORE (err u207))
(define-constant MAX_PERSONALITY_VERSIONS u1000)
(define-constant MAX_PLATFORMS u20)
(define-constant CONSISTENCY_MULTIPLIER u100)
(define-constant AUTHENTICITY_THRESHOLD u75)

;; Data Variables
(define-data-var next-personality-id uint u1)
(define-data-var total-personalities uint u0)
(define-data-var authenticity-baseline uint u50)
(define-data-var global-consistency-score uint u0)

;; Data Maps
(define-map personality-versions
    { personality-id: uint }
    {
        user: principal,
        platform: (string-ascii 20),
        version-tag: (string-ascii 50),
        authenticity-score: uint,
        consistency-rating: uint,
        engagement-metrics: uint,
        content-frequency: uint,
        persona-traits: (list 10 (string-ascii 30)),
        creation-timestamp: uint,
        last-updated: uint,
        is-active: bool,
        parent-version: (optional uint)
    }
)

(define-map user-personality-branches
    { user: principal, platform: (string-ascii 20) }
    {
        current-version: uint,
        total-versions: uint,
        branch-history: (list 50 uint),
        avg-consistency: uint,
        platform-authenticity: uint,
        last-commit: uint
    }
)

(define-map platform-statistics
    { platform: (string-ascii 20) }
    {
        total-users: uint,
        avg-authenticity: uint,
        avg-consistency: uint,
        most-authentic-score: uint,
        platform-variance: uint
    }
)

(define-map authenticity-conflicts
    { conflict-id: uint }
    {
        user: principal,
        platform-a: (string-ascii 20),
        platform-b: (string-ascii 20),
        consistency-delta: uint,
        severity-level: uint,
        resolution-status: (string-ascii 20),
        timestamp: uint
    }
)

(define-map personality-commits
    { commit-id: uint }
    {
        personality-id: uint,
        commit-message: (string-ascii 100),
        changes-made: (list 5 (string-ascii 50)),
        authenticity-impact: uint,
        timestamp: uint,
        author: principal
    }
)

;; Private Functions

(define-private (calculate-consistency-score (traits-a (list 10 (string-ascii 30))) (traits-b (list 10 (string-ascii 30))))
    (let (
        (len-a (len traits-a))
        (len-b (len traits-b))
        (total-traits (+ len-a len-b))
    )
        (if (> total-traits u0)
            ;; Simplified consistency calculation based on list lengths similarity
            (let (
                (similarity (if (> len-a len-b) (/ len-b len-a) (/ len-a len-b)))
            )
                (* similarity CONSISTENCY_MULTIPLIER)
            )
            u0
        )
    )
)

(define-private (calculate-authenticity-score (consistency-rating uint) (engagement-metrics uint) (content-frequency uint))
    (let (
        (consistency-weight (* consistency-rating u40))
        (engagement-weight (* engagement-metrics u30))
        (frequency-weight (* content-frequency u30))
        (total-score (/ (+ consistency-weight engagement-weight frequency-weight) u100))
    )
        (if (<= total-score u100) total-score u100)
    )
)

(define-private (update-platform-stats (platform (string-ascii 20)) (authenticity uint) (consistency uint))
    (let (
        (current-stats (default-to
            { total-users: u0, avg-authenticity: u0, avg-consistency: u0, most-authentic-score: u0, platform-variance: u0 }
            (map-get? platform-statistics { platform: platform })
        ))
        (new-total-users (+ (get total-users current-stats) u1))
        (new-avg-auth (/ (+ (* (get avg-authenticity current-stats) (get total-users current-stats)) authenticity) new-total-users))
        (new-avg-cons (/ (+ (* (get avg-consistency current-stats) (get total-users current-stats)) consistency) new-total-users))
        (new-most-auth (if (> (get most-authentic-score current-stats) authenticity) (get most-authentic-score current-stats) authenticity))
    )
        (map-set platform-statistics
            { platform: platform }
            {
                total-users: new-total-users,
                avg-authenticity: new-avg-auth,
                avg-consistency: new-avg-cons,
                most-authentic-score: new-most-auth,
                platform-variance: (if (> new-avg-auth u50) (- new-avg-auth u50) (- u50 new-avg-auth))
            }
        )
        (ok true)
    )
)

(define-private (detect-authenticity-conflict (user principal) (platform-a (string-ascii 20)) (platform-b (string-ascii 20)))
    (let (
        (branch-a (map-get? user-personality-branches { user: user, platform: platform-a }))
        (branch-b (map-get? user-personality-branches { user: user, platform: platform-b }))
    )
        (match branch-a
            data-a
                (match branch-b
                    data-b
                        (let (
                            (consistency-delta (if (> (get avg-consistency data-a) (get avg-consistency data-b))
                                (- (get avg-consistency data-a) (get avg-consistency data-b))
                                (- (get avg-consistency data-b) (get avg-consistency data-a))
                            ))
                        )
                            (ok consistency-delta)
                        )
                    (ok u0)
                )
            (ok u0)
        )
    )
)

;; Public Functions

(define-public (create-personality-version
    (platform (string-ascii 20))
    (version-tag (string-ascii 50))
    (persona-traits (list 10 (string-ascii 30)))
    (engagement-metrics uint)
    (content-frequency uint)
    (parent-version (optional uint))
)
    (let (
        (personality-id (var-get next-personality-id))
        (consistency-rating u75) ;; Default initial consistency
        (authenticity-score (calculate-authenticity-score consistency-rating engagement-metrics content-frequency))
    )
        (asserts! (< personality-id MAX_PERSONALITY_VERSIONS) ERR_INVALID_PERSONALITY_ID)
        (asserts! (<= (len persona-traits) u10) ERR_INVALID_PLATFORM)
        
        (map-set personality-versions
            { personality-id: personality-id }
            {
                user: tx-sender,
                platform: platform,
                version-tag: version-tag,
                authenticity-score: authenticity-score,
                consistency-rating: consistency-rating,
                engagement-metrics: engagement-metrics,
                content-frequency: content-frequency,
                persona-traits: persona-traits,
                creation-timestamp: stacks-block-height,
                last-updated: stacks-block-height,
                is-active: true,
                parent-version: parent-version
            }
        )
        
        (let (
            (current-branch (default-to
                { current-version: personality-id, total-versions: u1, branch-history: (list personality-id), avg-consistency: consistency-rating, platform-authenticity: authenticity-score, last-commit: stacks-block-height }
                (map-get? user-personality-branches { user: tx-sender, platform: platform })
            ))
            (new-history (unwrap-panic (as-max-len? (append (get branch-history current-branch) personality-id) u50)))
        )
            (map-set user-personality-branches
                { user: tx-sender, platform: platform }
                {
                    current-version: personality-id,
                    total-versions: (+ (get total-versions current-branch) u1),
                    branch-history: new-history,
                    avg-consistency: (/ (+ (* (get avg-consistency current-branch) (get total-versions current-branch)) consistency-rating) (+ (get total-versions current-branch) u1)),
                    platform-authenticity: authenticity-score,
                    last-commit: stacks-block-height
                }
            )
        )
        
        (unwrap-panic (update-platform-stats platform authenticity-score consistency-rating))
        
        (var-set next-personality-id (+ personality-id u1))
        (var-set total-personalities (+ (var-get total-personalities) u1))
        
        (ok personality-id)
    )
)

(define-public (update-personality-traits (personality-id uint) (new-traits (list 10 (string-ascii 30))))
    (let (
        (personality-data (unwrap! (map-get? personality-versions { personality-id: personality-id }) ERR_PERSONALITY_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (get user personality-data)) ERR_NOT_AUTHORIZED)
        (asserts! (get is-active personality-data) ERR_PERSONALITY_NOT_FOUND)
        
        (let (
            (old-traits (get persona-traits personality-data))
            (consistency-score (calculate-consistency-score old-traits new-traits))
            (new-authenticity (calculate-authenticity-score consistency-score (get engagement-metrics personality-data) (get content-frequency personality-data)))
        )
            (map-set personality-versions
                { personality-id: personality-id }
                (merge personality-data {
                    persona-traits: new-traits,
                    consistency-rating: consistency-score,
                    authenticity-score: new-authenticity,
                    last-updated: stacks-block-height
                })
            )
            (ok consistency-score)
        )
    )
)

(define-public (merge-personality-branches (base-personality-id uint) (feature-personality-id uint))
    (let (
        (base-data (unwrap! (map-get? personality-versions { personality-id: base-personality-id }) ERR_PERSONALITY_NOT_FOUND))
        (feature-data (unwrap! (map-get? personality-versions { personality-id: feature-personality-id }) ERR_PERSONALITY_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (get user base-data)) ERR_NOT_AUTHORIZED)
        (asserts! (is-eq (get user base-data) (get user feature-data)) ERR_NOT_AUTHORIZED)
        
        (let (
            (consistency-check (calculate-consistency-score (get persona-traits base-data) (get persona-traits feature-data)))
        )
            (asserts! (>= consistency-check u50) ERR_MERGE_CONFLICT)
            
            (let (
                (merged-traits (get persona-traits feature-data)) ;; Use feature traits
                (avg-engagement (/ (+ (get engagement-metrics base-data) (get engagement-metrics feature-data)) u2))
                (avg-frequency (/ (+ (get content-frequency base-data) (get content-frequency feature-data)) u2))
                (new-authenticity (calculate-authenticity-score consistency-check avg-engagement avg-frequency))
            )
                (map-set personality-versions
                    { personality-id: base-personality-id }
                    (merge base-data {
                        persona-traits: merged-traits,
                        engagement-metrics: avg-engagement,
                        content-frequency: avg-frequency,
                        authenticity-score: new-authenticity,
                        consistency-rating: consistency-check,
                        last-updated: stacks-block-height
                    })
                )
                
                ;; Deactivate feature branch
                (map-set personality-versions
                    { personality-id: feature-personality-id }
                    (merge feature-data { is-active: false })
                )
                
                (ok base-personality-id)
            )
        )
    )
)

(define-public (rollback-personality (personality-id uint) (target-version uint))
    (let (
        (personality-data (unwrap! (map-get? personality-versions { personality-id: personality-id }) ERR_PERSONALITY_NOT_FOUND))
        (target-data (unwrap! (map-get? personality-versions { personality-id: target-version }) ERR_PERSONALITY_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (get user personality-data)) ERR_NOT_AUTHORIZED)
        (asserts! (is-eq (get user personality-data) (get user target-data)) ERR_NOT_AUTHORIZED)
        
        (map-set personality-versions
            { personality-id: personality-id }
            (merge personality-data {
                persona-traits: (get persona-traits target-data),
                authenticity-score: (get authenticity-score target-data),
                consistency-rating: (get consistency-rating target-data),
                engagement-metrics: (get engagement-metrics target-data),
                last-updated: stacks-block-height
            })
        )
        (ok true)
    )
)

;; Read-only Functions

(define-read-only (get-personality-version (personality-id uint))
    (map-get? personality-versions { personality-id: personality-id })
)

(define-read-only (get-user-branches (user principal) (platform (string-ascii 20)))
    (map-get? user-personality-branches { user: user, platform: platform })
)

(define-read-only (get-platform-statistics (platform (string-ascii 20)))
    (map-get? platform-statistics { platform: platform })
)

(define-read-only (get-authenticity-conflicts (conflict-id uint))
    (map-get? authenticity-conflicts { conflict-id: conflict-id })
)

(define-read-only (calculate-cross-platform-consistency (user principal) (platform-a (string-ascii 20)) (platform-b (string-ascii 20)))
    (let (
        (branch-a (map-get? user-personality-branches { user: user, platform: platform-a }))
        (branch-b (map-get? user-personality-branches { user: user, platform: platform-b }))
    )
        (match branch-a
            data-a
                (match branch-b
                    data-b
                        (let (
                            (consistency-delta (if (> (get avg-consistency data-a) (get avg-consistency data-b))
                                (- (get avg-consistency data-a) (get avg-consistency data-b))
                                (- (get avg-consistency data-b) (get avg-consistency data-a))
                            ))
                        )
                            (ok (- u100 (if (<= consistency-delta u100) consistency-delta u100)))
                        )
                    (ok u50) ;; Default consistency if second branch not found
                )
            (ok u50) ;; Default consistency if first branch not found
        )
    )
)

(define-read-only (get-user-authenticity-score (user principal))
    (let (
        (instagram-branch (map-get? user-personality-branches { user: user, platform: "instagram" }))
        (twitter-branch (map-get? user-personality-branches { user: user, platform: "twitter" }))
        (tiktok-branch (map-get? user-personality-branches { user: user, platform: "tiktok" }))
    )
        (let (
            (instagram-auth (match instagram-branch branch-data (get platform-authenticity branch-data) u0))
            (twitter-auth (match twitter-branch branch-data (get platform-authenticity branch-data) u0))
            (tiktok-auth (match tiktok-branch branch-data (get platform-authenticity branch-data) u0))
            (total-authenticity (+ instagram-auth twitter-auth tiktok-auth))
            (platform-count (+ 
                (if (is-some instagram-branch) u1 u0)
                (if (is-some twitter-branch) u1 u0)
                (if (is-some tiktok-branch) u1 u0)
            ))
        )
            (if (> platform-count u0)
                (ok (/ total-authenticity platform-count))
                (ok u0)
            )
        )
    )
)

(define-read-only (get-contract-stats)
    (ok {
        total-personalities: (var-get total-personalities),
        next-personality-id: (var-get next-personality-id),
        authenticity-baseline: (var-get authenticity-baseline),
        global-consistency: (var-get global-consistency-score),
        contract-owner: CONTRACT_OWNER
    })
)

