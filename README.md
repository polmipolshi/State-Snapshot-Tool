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
