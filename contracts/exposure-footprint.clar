;; Exposure Footprint Contract
;; Spatial join of asset locations with wind swaths
;; This contract manages insured assets and their exposure to cyclone wind fields

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-authorized (err u201))
(define-constant err-invalid-coordinates (err u202))
(define-constant err-asset-not-found (err u203))
(define-constant err-already-registered (err u204))
(define-constant err-invalid-value (err u205))
(define-constant err-asset-inactive (err u206))
(define-constant err-exposure-not-found (err u207))

;; Data Variables
(define-data-var asset-counter uint u0)
(define-data-var exposure-counter uint u0)
(define-data-var min-distance-threshold uint u50) ;; Distance threshold in km

;; Data Maps

;; Store registered assets
(define-map assets
  { asset-id: uint }
  {
    owner: principal,
    asset-name: (string-ascii 128),
    lat: int,
    lon: int,
    insured-value: uint,
    coverage-start: uint,
    coverage-end: uint,
    is-active: bool,
    registered-at: uint
  }
)

;; Store asset exposure to cyclones
(define-map asset-exposure
  { exposure-id: uint }
  {
    asset-id: uint,
    cyclone-id: uint,
    distance-to-center: uint,
    max-wind-speed-at-asset: uint,
    max-gust-speed-at-asset: uint,
    exposure-timestamp: uint,
    is-impacted: bool
  }
)

;; Map assets to their exposures
(define-map asset-to-exposures
  { asset-id: uint, cyclone-id: uint }
  { exposure-id: uint }
)

;; Store exposure zone definitions
(define-map exposure-zones
  { zone-id: uint }
  {
    zone-name: (string-ascii 64),
    min-lat: int,
    max-lat: int,
    min-lon: int,
    max-lon: int,
    risk-multiplier: uint
  }
)

;; Asset Management Functions

(define-public (register-asset
  (asset-name (string-ascii 128))
  (lat int)
  (lon int)
  (insured-value uint)
  (coverage-duration uint)
)
  (let
    (
      (asset-id (+ (var-get asset-counter) u1))
      (current-block stacks-block-height)
    )
    (asserts! (and (>= lat -90000) (<= lat 90000)) err-invalid-coordinates)
    (asserts! (and (>= lon -180000) (<= lon 180000)) err-invalid-coordinates)
    (asserts! (> insured-value u0) err-invalid-value)
    (asserts! (> coverage-duration u0) err-invalid-value)
    
    (map-set assets
      { asset-id: asset-id }
      {
        owner: tx-sender,
        asset-name: asset-name,
        lat: lat,
        lon: lon,
        insured-value: insured-value,
        coverage-start: current-block,
        coverage-end: (+ current-block coverage-duration),
        is-active: true,
        registered-at: current-block
      }
    )
    (var-set asset-counter asset-id)
    (ok asset-id)
  )
)

(define-public (update-asset-coverage
  (asset-id uint)
  (new-insured-value uint)
  (additional-duration uint)
)
  (let
    (
      (asset (unwrap! (map-get? assets { asset-id: asset-id }) err-asset-not-found))
    )
    (asserts! (is-eq tx-sender (get owner asset)) err-not-authorized)
    (asserts! (get is-active asset) err-asset-inactive)
    (asserts! (> new-insured-value u0) err-invalid-value)
    
    (ok (map-set assets
      { asset-id: asset-id }
      (merge asset {
        insured-value: new-insured-value,
        coverage-end: (+ (get coverage-end asset) additional-duration)
      })
    ))
  )
)

(define-public (deactivate-asset (asset-id uint))
  (let
    (
      (asset (unwrap! (map-get? assets { asset-id: asset-id }) err-asset-not-found))
    )
    (asserts! (is-eq tx-sender (get owner asset)) err-not-authorized)
    (ok (map-set assets
      { asset-id: asset-id }
      (merge asset { is-active: false })
    ))
  )
)

;; Exposure Calculation Functions

(define-public (record-asset-exposure
  (asset-id uint)
  (cyclone-id uint)
  (distance-to-center uint)
  (max-wind-speed uint)
  (max-gust-speed uint)
)
  (let
    (
      (asset (unwrap! (map-get? assets { asset-id: asset-id }) err-asset-not-found))
      (exposure-id (+ (var-get exposure-counter) u1))
      (is-impacted (< distance-to-center (var-get min-distance-threshold)))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get owner asset))) err-not-authorized)
    (asserts! (get is-active asset) err-asset-inactive)
    (asserts! (and (>= stacks-block-height (get coverage-start asset)) (<= stacks-block-height (get coverage-end asset))) err-not-authorized)
    
    (map-set asset-exposure
      { exposure-id: exposure-id }
      {
        asset-id: asset-id,
        cyclone-id: cyclone-id,
        distance-to-center: distance-to-center,
        max-wind-speed-at-asset: max-wind-speed,
        max-gust-speed-at-asset: max-gust-speed,
        exposure-timestamp: stacks-block-height,
        is-impacted: is-impacted
      }
    )
    
    (map-set asset-to-exposures
      { asset-id: asset-id, cyclone-id: cyclone-id }
      { exposure-id: exposure-id }
    )
    
    (var-set exposure-counter exposure-id)
    (ok exposure-id)
  )
)

(define-public (update-exposure-impact
  (exposure-id uint)
  (new-wind-speed uint)
  (new-gust-speed uint)
)
  (let
    (
      (exposure (unwrap! (map-get? asset-exposure { exposure-id: exposure-id }) err-exposure-not-found))
      (asset (unwrap! (map-get? assets { asset-id: (get asset-id exposure) }) err-asset-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get owner asset))) err-not-authorized)
    
    (ok (map-set asset-exposure
      { exposure-id: exposure-id }
      (merge exposure {
        max-wind-speed-at-asset: new-wind-speed,
        max-gust-speed-at-asset: new-gust-speed,
        exposure-timestamp: stacks-block-height
      })
    ))
  )
)

;; Exposure Zone Functions

(define-public (define-exposure-zone
  (zone-id uint)
  (zone-name (string-ascii 64))
  (min-lat int)
  (max-lat int)
  (min-lon int)
  (max-lon int)
  (risk-multiplier uint)
)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= min-lat -90000) (<= max-lat 90000)) err-invalid-coordinates)
    (asserts! (and (>= min-lon -180000) (<= max-lon 180000)) err-invalid-coordinates)
    (asserts! (< min-lat max-lat) err-invalid-coordinates)
    (asserts! (< min-lon max-lon) err-invalid-coordinates)
    
    (ok (map-set exposure-zones
      { zone-id: zone-id }
      {
        zone-name: zone-name,
        min-lat: min-lat,
        max-lat: max-lat,
        min-lon: min-lon,
        max-lon: max-lon,
        risk-multiplier: risk-multiplier
      }
    ))
  )
)

;; Administrative Functions

(define-public (set-distance-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-threshold u0) err-invalid-value)
    (ok (var-set min-distance-threshold new-threshold))
  )
)

;; Read-only Functions

(define-read-only (get-asset-info (asset-id uint))
  (map-get? assets { asset-id: asset-id })
)

(define-read-only (get-exposure-info (exposure-id uint))
  (map-get? asset-exposure { exposure-id: exposure-id })
)

(define-read-only (get-asset-exposure-by-cyclone (asset-id uint) (cyclone-id uint))
  (match (map-get? asset-to-exposures { asset-id: asset-id, cyclone-id: cyclone-id })
    exposure-ref (map-get? asset-exposure { exposure-id: (get exposure-id exposure-ref) })
    none
  )
)

(define-read-only (get-exposure-zone (zone-id uint))
  (map-get? exposure-zones { zone-id: zone-id })
)

(define-read-only (is-asset-in-coverage (asset-id uint))
  (match (map-get? assets { asset-id: asset-id })
    asset (and 
      (get is-active asset)
      (>= stacks-block-height (get coverage-start asset))
      (<= stacks-block-height (get coverage-end asset))
    )
    false
  )
)

(define-read-only (get-asset-counter)
  (var-get asset-counter)
)

(define-read-only (get-exposure-counter)
  (var-get exposure-counter)
)

(define-read-only (get-distance-threshold)
  (var-get min-distance-threshold)
)

(define-read-only (get-contract-owner)
  contract-owner
)

;; title: exposure-footprint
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

