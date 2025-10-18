# 📸 State Snapshot Tool

A powerful Clarity smart contract for capturing and inspecting blockchain state snapshots on Stacks

## 🎯 Overview

The State Snapshot Tool enables developers to create, manage, and inspect snapshots of smart contract states on the Stacks blockchain. Perfect for debugging, auditing, and understanding contract behavior over time.

## ✨ Features

- 📊 **Create State Snapshots**: Capture contract state at specific block heights
- 🔍 **Inspect Data**: Query snapshot data with flexible value types
- 👥 **Access Control**: Granular permissions for create, read, and manage operations
- 📝 **Metadata Tracking**: Store names, descriptions, and timestamps
- 🔄 **Batch Operations**: Add multiple data points efficiently
- ⚡ **Active/Inactive States**: Control snapshot visibility and usage
- 🆚 **Snapshot Comparison Engine**: Compare snapshots to identify changes, additions, and deletions
- 📊 **Analytics Engine**: Statistical analysis, trend tracking, and growth rate calculations across snapshots
- 🏷️ **Tagging System**: Multi-tag support, tag-based filtering, and advanced organization for snapshots

## 🚀 Quick Start

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testing

### Installation

1. Clone or copy the contract into your Clarinet project:
```bash
clarinet new my-snapshot-project
cd my-snapshot-project
```

2. Copy `state-snapshot-tool.clar` to the `contracts/` directory

3. Deploy locally:
```bash
clarinet console
```

## 💡 Usage Examples

### Creating a Snapshot

```clarity
(contract-call? .state-snapshot-tool create-snapshot 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.my-contract
  "Balance Snapshot v1"
  "Snapshot of user balances before upgrade")
```

### Adding Data to Snapshot

```clarity
(contract-call? .state-snapshot-tool add-snapshot-data
  u1                    ;; snapshot-id
  "user-balance-alice"  ;; key
  "uint"               ;; value-type
  none                 ;; string-value
  (some u1000)         ;; uint-value
  none                 ;; bool-value
  none)                ;; principal-value
```

### Querying Snapshot Data

```clarity
(contract-call? .state-snapshot-tool get-snapshot-data u1 "user-balance-alice")
```

### Managing Permissions

```clarity
;; Grant permissions (owner only)
(contract-call? .state-snapshot-tool grant-permissions
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  true   ;; can-create
  true   ;; can-read
  false) ;; can-manage
```

### Comparing Snapshots

```clarity
;; Create a comparison between two snapshots
(contract-call? .state-snapshot-tool create-snapshot-comparison u1 u2)

;; Compare a specific key between snapshots
(contract-call? .state-snapshot-tool compare-snapshot-key u1 u2 "user-balance-alice")

;; Get detailed difference for a key
(contract-call? .state-snapshot-tool get-key-difference u1 u2 "user-balance-alice")

;; Check if a key has changed
(contract-call? .state-snapshot-tool has-key-changed u1 u2 "user-balance-alice")
```

### Analytics and Statistics

```clarity
;; Get statistical analysis for a key across multiple snapshots
(contract-call? .state-snapshot-tool get-key-statistics (list u1 u2 u3 u4) "user-balance-alice")

;; Analyze trend patterns over time
(contract-call? .state-snapshot-tool analyze-key-trend (list u1 u2 u3 u4) "user-balance-alice")

;; Calculate growth rate between two values
(contract-call? .state-snapshot-tool calculate-growth-rate u1000 u1500)

;; Get distribution analysis
(contract-call? .state-snapshot-tool get-key-distribution (list u1 u2 u3) "user-balance-alice")

;; Historical summary for a user
(contract-call? .state-snapshot-tool get-historical-summary 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u7)
```

### Tagging and Organization

```clarity
;; Create a tag with description
(contract-call? .state-snapshot-tool create-tag "production" "Production environment snapshots")

;; Add a tag to a snapshot
(contract-call? .state-snapshot-tool add-tag-to-snapshot u1 "production")

;; Get all tags for a snapshot
(contract-call? .state-snapshot-tool get-snapshot-tags u1)

;; Find all snapshots with a specific tag
(contract-call? .state-snapshot-tool get-snapshots-by-tag "production")

;; Check if snapshot has a tag
(contract-call? .state-snapshot-tool snapshot-has-tag u1 "production")

;; Get tag usage statistics
(contract-call? .state-snapshot-tool get-tag-usage-stats "production")

;; Remove a tag from a snapshot
(contract-call? .state-snapshot-tool remove-tag-from-snapshot u1 "production")
```

## 📚 API Reference

### Public Functions

#### `create-snapshot`
Creates a new state snapshot
- **Parameters**: `target-contract`, `name`, `description`
- **Returns**: `snapshot-id`
- **Access**: Authorized users only

#### `add-snapshot-data`
Adds data to an existing snapshot
- **Parameters**: `snapshot-id`, `key`, `value-type`, `string-val`, `uint-val`, `bool-val`, `principal-val`
- **Access**: Snapshot creator or owner

#### `batch-add-data`
Adds multiple data points in a single transaction
- **Parameters**: Lists of keys and values (max 10 items)
- **Access**: Snapshot creator or owner

#### `grant-permissions` / `revoke-permissions`
Manages user permissions
- **Access**: Contract owner only

#### `activate-snapshot` / `deactivate-snapshot`
Controls snapshot active state
- **Access**: Snapshot creator or owner

#### `create-snapshot-comparison`
Creates a comparison analysis between two snapshots
- **Parameters**: `base-snapshot-id`, `target-snapshot-id`
- **Returns**: `comparison-id`
- **Access**: Authorized users only

### Read-Only Functions

#### `get-snapshot`
Retrieves snapshot metadata
- **Parameters**: `snapshot-id`
- **Returns**: Snapshot details or `none`

#### `get-snapshot-data`
Queries specific data from a snapshot
- **Parameters**: `snapshot-id`, `key`
- **Returns**: Data object or `none`

#### `get-user-snapshots`
Lists all snapshots created by a user
- **Parameters**: `user`
- **Returns**: List of snapshot IDs

#### `get-total-snapshots`
Returns total number of snapshots created

#### `get-snapshot-tags`
Retrieves all tags for a snapshot
- **Parameters**: `snapshot-id`
- **Returns**: List of tags

#### `get-snapshots-by-tag`
Finds all snapshots with a specific tag
- **Parameters**: `tag`
- **Returns**: List of snapshot IDs

#### `snapshot-has-tag`
Checks if a snapshot has a specific tag
- **Parameters**: `snapshot-id`, `tag`
- **Returns**: Boolean

#### `get-tag-usage-stats`
Gets comprehensive statistics for a tag
- **Parameters**: `tag`
- **Returns**: Usage stats including creator, count, and metadata

#### `compare-snapshot-key`
Compares a specific key between two snapshots
- **Parameters**: `base-snapshot-id`, `target-snapshot-id`, `key`
- **Returns**: Status ("unchanged", "modified", "added", "removed", "not-found")

#### `get-key-difference`
Gets detailed difference information for a key
- **Parameters**: `base-snapshot-id`, `target-snapshot-id`, `key`
- **Returns**: Difference object with base/target values and status

#### `has-key-changed`
Checks if a key has changed between snapshots
- **Parameters**: `base-snapshot-id`, `target-snapshot-id`, `key`
- **Returns**: Boolean indicating if key changed

#### `calculate-key-analytics`
Performs statistical analysis on a key across multiple snapshots
- **Parameters**: `snapshot-ids`, `key`
- **Returns**: Analytics summary with calculation metadata
- **Access**: Authorized users only

#### `get-key-statistics`
Gets statistical metrics for a key across snapshots
- **Parameters**: `snapshot-ids`, `key`
- **Returns**: Statistics object with sample analysis

#### `analyze-key-trend`
Analyzes trend patterns for a key over time
- **Parameters**: `snapshot-ids`, `key`
- **Returns**: Trend analysis with direction and patterns

#### `calculate-growth-rate`
Calculates growth rate between two values
- **Parameters**: `old-value`, `new-value`
- **Returns**: Growth rate with percentage change and direction

#### `add-tag-to-snapshot`
Tags a snapshot for organization and filtering
- **Parameters**: `snapshot-id`, `tag`
- **Returns**: Success confirmation
- **Access**: Snapshot creator or owner

#### `create-tag`
Creates a new tag with description
- **Parameters**: `tag`, `description`
- **Returns**: Success confirmation
- **Access**: Authorized users only

#### `bulk-tag-snapshots`
Tags multiple snapshots at once
- **Parameters**: `snapshot-ids`, `tag`
- **Returns**: Number of snapshots tagged
- **Access**: Authorized users only

## 🔧 Data Types

The contract supports storing multiple value types:
- **Strings**: Text data up to 256 characters
- **Uints**: Unsigned integers
- **Booleans**: True/false values  
- **Principals**: Stacks addresses

## 🛡️ Security Features

- **Owner Controls**: Only contract owner can manage permissions
- **Creator Rights**: Snapshot creators control their own snapshots
- **Access Levels**: Granular permissions for different operations
- **State Management**: Active/inactive snapshot controls

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

Create a local deployment:
```bash
clarinet integrate
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Submit a pull request

## 📄 License

MIT License - see LICENSE file for details

## 🔗 Links

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)

---

Made with ❤️ for the Stacks ecosystem
