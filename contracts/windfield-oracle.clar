;; Windfield Oracle Contract
;; Best-track plus parametric wind field modeling to grid
;; This contract manages cyclone tracking data and wind field models

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-coordinates (err u102))
(define-constant err-cyclone-not-found (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-wind-speed (err u105))
(define-constant err-invalid-grid (err u106))

;; Data Variables
(define-data-var cyclone-counter uint u0)
(define-data-var grid-resolution uint u10) ;; Grid resolution in km

;; Data Maps

;; Store cyclone tracking information
(define-map cyclones
  { cyclone-id: uint }
  {
    name: (string-ascii 64),
    center-lat: int,
    center-lon: int,
    max-wind-speed: uint,
    central-pressure: uint,
    timestamp: uint,
    is-active: bool,
    recorded-by: principal
  }
)

;; Store wind field data on a grid
(define-map wind-field-grid
  { cyclone-id: uint, grid-lat: int, grid-lon: int }
  {
    wind-speed: uint,
    wind-direction: uint,
    gust-speed: uint,
    timestamp: uint
  }
)

;; Store authorized data providers
(define-map authorized-providers
  { provider: principal }
  { is-authorized: bool, added-at: uint }
)

;; Store cyclone path tracking
(define-map cyclone-path
  { cyclone-id: uint, path-index: uint }
  {
    lat: int,
    lon: int,
    wind-speed: uint,
    timestamp: uint
  }
)

;; Authorization Functions

(define-public (add-authorized-provider (provider principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-providers
      { provider: provider }
      { is-authorized: true, added-at: stacks-block-height }
    ))
  )
)

(define-public (remove-authorized-provider (provider principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete authorized-providers { provider: provider }))
  )
)

(define-read-only (is-authorized-provider (provider principal))
  (default-to false
    (get is-authorized (map-get? authorized-providers { provider: provider }))
  )
)

;; Cyclone Management Functions

(define-public (record-cyclone
  (name (string-ascii 64))
  (center-lat int)
  (center-lon int)
  (max-wind-speed uint)
  (central-pressure uint)
)
  (let
    (
      (cyclone-id (+ (var-get cyclone-counter) u1))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-authorized-provider tx-sender)) err-not-authorized)
    (asserts! (and (>= center-lat -90000) (<= center-lat 90000)) err-invalid-coordinates)
    (asserts! (and (>= center-lon -180000) (<= center-lon 180000)) err-invalid-coordinates)
    (asserts! (> max-wind-speed u0) err-invalid-wind-speed)
    
    (map-set cyclones
      { cyclone-id: cyclone-id }
      {
        name: name,
        center-lat: center-lat,
        center-lon: center-lon,
        max-wind-speed: max-wind-speed,
        central-pressure: central-pressure,
        timestamp: stacks-block-height,
        is-active: true,
        recorded-by: tx-sender
      }
    )
    (var-set cyclone-counter cyclone-id)
    (ok cyclone-id)
  )
)

(define-public (update-cyclone-status
  (cyclone-id uint)
  (new-center-lat int)
  (new-center-lon int)
  (new-max-wind-speed uint)
  (new-central-pressure uint)
)
  (let
    (
      (cyclone (unwrap! (map-get? cyclones { cyclone-id: cyclone-id }) err-cyclone-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-authorized-provider tx-sender)) err-not-authorized)
    (asserts! (and (>= new-center-lat -90000) (<= new-center-lat 90000)) err-invalid-coordinates)
    (asserts! (and (>= new-center-lon -180000) (<= new-center-lon 180000)) err-invalid-coordinates)
    (asserts! (> new-max-wind-speed u0) err-invalid-wind-speed)
    
    (ok (map-set cyclones
      { cyclone-id: cyclone-id }
      (merge cyclone {
        center-lat: new-center-lat,
        center-lon: new-center-lon,
        max-wind-speed: new-max-wind-speed,
        central-pressure: new-central-pressure,
        timestamp: stacks-block-height
      })
    ))
  )
)

(define-public (deactivate-cyclone (cyclone-id uint))
  (let
    (
      (cyclone (unwrap! (map-get? cyclones { cyclone-id: cyclone-id }) err-cyclone-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-authorized-provider tx-sender)) err-not-authorized)
    (ok (map-set cyclones
      { cyclone-id: cyclone-id }
      (merge cyclone { is-active: false })
    ))
  )
)

;; Wind Field Grid Functions

(define-public (record-wind-field-data
  (cyclone-id uint)
  (grid-lat int)
  (grid-lon int)
  (wind-speed uint)
  (wind-direction uint)
  (gust-speed uint)
)
  (begin
    (asserts! (or (is-eq tx-sender contract-owner) (is-authorized-provider tx-sender)) err-not-authorized)
    (asserts! (is-some (map-get? cyclones { cyclone-id: cyclone-id })) err-cyclone-not-found)
    (asserts! (and (>= grid-lat -90000) (<= grid-lat 90000)) err-invalid-coordinates)
    (asserts! (and (>= grid-lon -180000) (<= grid-lon 180000)) err-invalid-coordinates)
    (asserts! (<= wind-direction u360) err-invalid-wind-speed)
    
    (ok (map-set wind-field-grid
      { cyclone-id: cyclone-id, grid-lat: grid-lat, grid-lon: grid-lon }
      {
        wind-speed: wind-speed,
        wind-direction: wind-direction,
        gust-speed: gust-speed,
        timestamp: stacks-block-height
      }
    ))
  )
)

(define-public (record-cyclone-path-point
  (cyclone-id uint)
  (path-index uint)
  (lat int)
  (lon int)
  (wind-speed uint)
)
  (begin
    (asserts! (or (is-eq tx-sender contract-owner) (is-authorized-provider tx-sender)) err-not-authorized)
    (asserts! (is-some (map-get? cyclones { cyclone-id: cyclone-id })) err-cyclone-not-found)
    (asserts! (and (>= lat -90000) (<= lat 90000)) err-invalid-coordinates)
    (asserts! (and (>= lon -180000) (<= lon 180000)) err-invalid-coordinates)
    
    (ok (map-set cyclone-path
      { cyclone-id: cyclone-id, path-index: path-index }
      {
        lat: lat,
        lon: lon,
        wind-speed: wind-speed,
        timestamp: stacks-block-height
      }
    ))
  )
)

;; Read-only Functions

(define-read-only (get-cyclone-info (cyclone-id uint))
  (map-get? cyclones { cyclone-id: cyclone-id })
)

(define-read-only (get-wind-field-data (cyclone-id uint) (grid-lat int) (grid-lon int))
  (map-get? wind-field-grid { cyclone-id: cyclone-id, grid-lat: grid-lat, grid-lon: grid-lon })
)

(define-read-only (get-cyclone-path-point (cyclone-id uint) (path-index uint))
  (map-get? cyclone-path { cyclone-id: cyclone-id, path-index: path-index })
)

(define-read-only (get-cyclone-counter)
  (var-get cyclone-counter)
)

(define-read-only (get-grid-resolution)
  (var-get grid-resolution)
)

(define-read-only (get-contract-owner)
  contract-owner
)

;; title: windfield-oracle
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

