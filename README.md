# NFTrove

## Overview

NFTrove is a decentralized marketplace and SIP-009 compliant NFT platform that enables users to mint, trade, and manage premium digital assets securely on the Stacks blockchain. The system provides transparent ownership records, automated fee deductions, and administrative controls for marketplace regulation.

## Features

* **SIP-009 NFT Compliance:** Implements all required NFT trait functions including transfer, ownership queries, and token URI retrieval.
* **Minting System:** Users can create unique NFTs linked to digital content through immutable metadata URLs.
* **Marketplace Module:** Asset holders can list NFTs for sale, unlist them, and manage expiry deadlines for their offers.
* **Secure Purchases:** Buyers can purchase NFTs using STX, with automatic payment distribution between the seller and the platform.
* **Commission Handling:** A platform-wide configurable commission is deducted automatically on every sale.
* **Administrative Control:** The platform administrator can toggle suspension status and modify marketplace fees.

## Core Functions

### NFT Management

* **`mint (content-url)`** – Mints a new NFT with the provided content URL.
* **`transfer (asset-id from to)`** – Transfers an NFT between users while validating ownership.
* **`get-owner (asset-id)`** – Returns the current holder of a specific token.
* **`get-token-uri (asset-id)`** – Retrieves the metadata URI linked to a given token.
* **`get-last-token-id ()`** – Returns the most recently minted token ID.

### Marketplace Operations

* **`list-asset (asset-id cost deadline)`** – Lists an owned NFT for sale at a specific price and expiry.
* **`unlist-asset (asset-id)`** – Removes a listed NFT from sale.
* **`buy-asset (asset-id)`** – Executes a purchase transaction, transferring ownership and handling payments.
* **`update-deadline (asset-id new-deadline)`** – Extends the sale period of a listed NFT.

### Administrative Controls

* **`set-platform-commission (new-commission)`** – Updates the marketplace’s fee rate (max 10%).
* **`toggle-platform-suspension ()`** – Enables or disables platform operations globally.

## Data Structures

* **`asset-information`** – Maps each NFT ID to its holder, content URL, and originator.
* **`asset-offers`** – Tracks sale listings including cost, vendor, and expiry deadlines.
* **`premium-nft`** – SIP-009 compliant NFT definition for digital asset management.

## Error Codes

* `err-administrator-only` (u100): Restricted to the system administrator.
* `err-not-asset-owner` (u101): Caller is not the asset owner.
* `err-asset-not-found` (u102): NFT does not exist.
* `err-offer-not-found` (u103): No listing found for the asset.
* `err-insufficient-balance` (u104): Buyer lacks sufficient STX.
* `err-invalid-amount` (u105): Invalid cost or input value.
* `err-platform-suspended` (u106): Marketplace operations are paused.

## Access Control

* Only the **system administrator** can modify commission rates or suspend marketplace activities.
* Only **asset holders** can list, unlist, or transfer their NFTs.

## Utility

NFTrove enables a transparent, secure, and fee-regulated environment for digital asset exchange, making it ideal for creators, collectors, and decentralized art platforms seeking SIP-009 compatibility with integrated marketplace logic.
