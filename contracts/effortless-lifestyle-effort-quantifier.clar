;; Effortless Lifestyle Effort Quantifier
;; Calculates the work-to-appear-effortless ratio in lifestyle content creation
;; Tracks time spent curating, filtering, and captioning "spontaneous" moments

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INVALID_CONTENT_ID (err u101))
(define-constant ERR_CONTENT_NOT_FOUND (err u102))
(define-constant ERR_INVALID_TIME_VALUE (err u103))
(define-constant ERR_CONTENT_ALREADY_PUBLISHED (err u104))
(define-constant ERR_INSUFFICIENT_EFFORT_DATA (err u105))
(define-constant EFFORT_MULTIPLIER u1000) ;; For precision in ratios
(define-constant MAX_CONTENT_ITEMS u10000)
(define-constant MIN_EFFORT_THRESHOLD u60) ;; Minimum 60 seconds of effort

;; Data Variables
(define-data-var next-content-id uint u1)
(define-data-var total-content-tracked uint u0)
(define-data-var platform-count uint u5) ;; Instagram, TikTok, Twitter, LinkedIn, Snapchat

;; Data Maps
(define-map content-efforts
    { content-id: uint }
    {
        creator: principal,
        curation-time: uint,
        filtering-time: uint,
        editing-time: uint,
        caption-time: uint,
        total-effort: uint,
        perceived-spontaneity: uint,
        effort-ratio: uint,
        platform: (string-ascii 20),
        is-published: bool,
        timestamp: uint
    }
)

(define-map user-stats
    { user: principal }
    {
        total-items: uint,
        avg-effort-time: uint,
        avg-effort-ratio: uint,
        most-effortless-ratio: uint,
        total-curation-time: uint,
        authenticity-score: uint
    }
)

(define-map platform-analytics
    { platform: (string-ascii 20) }
    {
        total-content: uint,
        avg-effort-ratio: uint,
        total-effort-time: uint,
        peak-effort-ratio: uint
    }
)

(define-map effort-leaderboard
    { rank: uint }
    {
        user: principal,
        effort-ratio: uint,
        content-count: uint
    }
)

;; Private Functions

(define-private (calculate-effort-ratio (total-effort uint) (perceived-spontaneity uint))
    (if (> perceived-spontaneity u0)
        (* (/ total-effort perceived-spontaneity) EFFORT_MULTIPLIER)
        u0
    )
)

(define-private (calculate-authenticity-score (effort-ratio uint) (content-count uint))
    (let (
        (base-score (if (< effort-ratio u2000) u100 (- u100 (/ effort-ratio u50))))
        (experience-bonus (if (<= (* content-count u2) u50) (* content-count u2) u50))
        (total-score (+ base-score experience-bonus))
    )
        (if (<= total-score u100) total-score u100)
    )
)

(define-private (update-platform-stats (platform (string-ascii 20)) (effort-ratio uint) (total-effort uint))
    (let (
        (current-stats (default-to
            { total-content: u0, avg-effort-ratio: u0, total-effort-time: u0, peak-effort-ratio: u0 }
            (map-get? platform-analytics { platform: platform })
        ))
        (new-total-content (+ (get total-content current-stats) u1))
        (new-total-effort (+ (get total-effort-time current-stats) total-effort))
        (new-avg-ratio (/ (+ (* (get avg-effort-ratio current-stats) (get total-content current-stats)) effort-ratio) new-total-content))
        (new-peak-ratio (if (> (get peak-effort-ratio current-stats) effort-ratio) (get peak-effort-ratio current-stats) effort-ratio))
    )
        (map-set platform-analytics
            { platform: platform }
            {
                total-content: new-total-content,
                avg-effort-ratio: new-avg-ratio,
                total-effort-time: new-total-effort,
                peak-effort-ratio: new-peak-ratio
            }
        )
        (ok true)
    )
)

(define-private (update-user-stats (user principal) (total-effort uint) (effort-ratio uint))
    (let (
        (current-stats (default-to
            { total-items: u0, avg-effort-time: u0, avg-effort-ratio: u0, most-effortless-ratio: u0, total-curation-time: u0, authenticity-score: u0 }
            (map-get? user-stats { user: user })
        ))
        (new-total-items (+ (get total-items current-stats) u1))
        (new-total-curation (+ (get total-curation-time current-stats) total-effort))
        (new-avg-effort (/ new-total-curation new-total-items))
        (new-avg-ratio (/ (+ (* (get avg-effort-ratio current-stats) (get total-items current-stats)) effort-ratio) new-total-items))
        (new-most-effortless (if (< (get most-effortless-ratio current-stats) effort-ratio) (get most-effortless-ratio current-stats) effort-ratio))
        (new-authenticity (calculate-authenticity-score new-avg-ratio new-total-items))
    )
        (map-set user-stats
            { user: user }
            {
                total-items: new-total-items,
                avg-effort-time: new-avg-effort,
                avg-effort-ratio: new-avg-ratio,
                most-effortless-ratio: (if (is-eq (get total-items current-stats) u0) effort-ratio new-most-effortless),
                total-curation-time: new-total-curation,
                authenticity-score: new-authenticity
            }
        )
        (ok true)
    )
)

;; Public Functions

(define-public (record-content-effort
    (curation-time uint)
    (filtering-time uint)
    (editing-time uint)
    (caption-time uint)
    (perceived-spontaneity uint)
    (platform (string-ascii 20))
)
    (let (
        (content-id (var-get next-content-id))
        (total-effort (+ curation-time filtering-time editing-time caption-time))
        (effort-ratio (calculate-effort-ratio total-effort perceived-spontaneity))
    )
        (asserts! (>= total-effort MIN_EFFORT_THRESHOLD) ERR_INVALID_TIME_VALUE)
        (asserts! (> perceived-spontaneity u0) ERR_INVALID_TIME_VALUE)
        (asserts! (< content-id MAX_CONTENT_ITEMS) ERR_INVALID_CONTENT_ID)
        
        (map-set content-efforts
            { content-id: content-id }
            {
                creator: tx-sender,
                curation-time: curation-time,
                filtering-time: filtering-time,
                editing-time: editing-time,
                caption-time: caption-time,
                total-effort: total-effort,
                perceived-spontaneity: perceived-spontaneity,
                effort-ratio: effort-ratio,
                platform: platform,
                is-published: false,
                timestamp: stacks-block-height
            }
        )
        
        (unwrap-panic (update-user-stats tx-sender total-effort effort-ratio))
        (unwrap-panic (update-platform-stats platform effort-ratio total-effort))
        
        (var-set next-content-id (+ content-id u1))
        (var-set total-content-tracked (+ (var-get total-content-tracked) u1))
        
        (ok content-id)
    )
)

(define-public (publish-content (content-id uint))
    (let (
        (content-data (unwrap! (map-get? content-efforts { content-id: content-id }) ERR_CONTENT_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (get creator content-data)) ERR_NOT_AUTHORIZED)
        (asserts! (not (get is-published content-data)) ERR_CONTENT_ALREADY_PUBLISHED)
        
        (map-set content-efforts
            { content-id: content-id }
            (merge content-data { is-published: true })
        )
        (ok true)
    )
)

(define-public (update-perceived-spontaneity (content-id uint) (new-spontaneity uint))
    (let (
        (content-data (unwrap! (map-get? content-efforts { content-id: content-id }) ERR_CONTENT_NOT_FOUND))
        (new-effort-ratio (calculate-effort-ratio (get total-effort content-data) new-spontaneity))
    )
        (asserts! (is-eq tx-sender (get creator content-data)) ERR_NOT_AUTHORIZED)
        (asserts! (> new-spontaneity u0) ERR_INVALID_TIME_VALUE)
        
        (map-set content-efforts
            { content-id: content-id }
            (merge content-data { 
                perceived-spontaneity: new-spontaneity,
                effort-ratio: new-effort-ratio
            })
        )
        (ok new-effort-ratio)
    )
)

;; Read-only Functions

(define-read-only (get-content-effort (content-id uint))
    (map-get? content-efforts { content-id: content-id })
)

(define-read-only (get-user-stats (user principal))
    (map-get? user-stats { user: user })
)

(define-read-only (get-platform-analytics (platform (string-ascii 20)))
    (map-get? platform-analytics { platform: platform })
)

(define-read-only (get-effort-ratio (content-id uint))
    (match (map-get? content-efforts { content-id: content-id })
        content-data (ok (get effort-ratio content-data))
        ERR_CONTENT_NOT_FOUND
    )
)

(define-read-only (get-total-content-tracked)
    (var-get total-content-tracked)
)

(define-read-only (get-authenticity-ranking (user principal))
    (match (map-get? user-stats { user: user })
        user-data (ok (get authenticity-score user-data))
        (err u404)
    )
)

(define-read-only (calculate-global-effort-average)
    (let (
        (total-content (var-get total-content-tracked))
    )
        (if (> total-content u0)
            (ok (* EFFORT_MULTIPLIER u3)) ;; Placeholder calculation
            (ok u0)
        )
    )
)

(define-read-only (get-contract-info)
    (ok {
        total-content: (var-get total-content-tracked),
        next-content-id: (var-get next-content-id),
        platform-count: (var-get platform-count),
        contract-owner: CONTRACT_OWNER
    })
)

