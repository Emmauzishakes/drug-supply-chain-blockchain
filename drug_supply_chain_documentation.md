# Pharmaceutical Drug Supply Chain Smart Contract

## 1. Project Overview
The `DrugSupplyChain` smart contract (Solidity `^0.8.20`) implements an immutable pharmaceutical provenance and custody-tracking ledger on the Ethereum blockchain. It prevents counterfeit drug infiltration and unsafe distribution by restricting batch registration and recalls to a verified manufacturer, enforcing role-based custody transfers among whitelisted distributors and pharmacies, and blocking the movement of recalled or expired drug batches on-chain.

---

## 2. Repository Structure
```text
drug-supply-chain-blockchain/
├── DrugSupplyChain.sol
├── README.md
└── screenshots/
    ├── 01_contract_deployment.png
    ├── 02_authorize_participants.png
    ├── 03_transfer_and_history.png
    ├── 04_recall_blocks_transfer.png
    └── 05_unauthorized_access_revert.png
```

---

## 3. Smart Contract Architecture

### Roles & Access Control
* **`manufacturer` (`address public`)**: Assigned at deployment via `constructor()` to `msg.sender` (`0x5B38Da6a701c568545dCfcB03FcB875f56beddC4`). Holds exclusive privileges to authorize supply chain participants, register new drug batches, and initiate product recalls.
* **`authorizedParticipants` (`mapping(address => bool)`)**: On-chain whitelist of approved distributors and pharmacies permitted to receive and hold drug custody.

### State Variables & Data Structures
* **`struct Drug`**: Encapsulates batch metadata including `drugName`, `batchNumber`, `manufacturer`, `currentHolder`, `quantity`, `expiryDate` (Unix timestamp), `exists`, and `recalled`.
* **`drugs` (`mapping(string => Drug)`)**: Private mapping indexing each batch record by its unique `batchNumber`.
* **`drugHistory` (`mapping(string => address[])`)**: Append-only custody audit trail recording every address that has held a batch from manufacture to retail pharmacy.

### Functions & Events
| Function / Event | Visibility | Description |
| :--- | :--- | :--- |
| `authorizeParticipant(address)` | `public` | Manufacturer-only function that whitelists a non-zero distributor/pharmacy address and emits `ParticipantAuthorized`. |
| `registerDrug(...)` | `public` | Manufacturer-only function creating a unique batch with positive quantity and future expiry timestamp; emits `DrugRegistered`. |
| `transferDrug(string, address)` | `public` | Transfers custody from `currentHolder` to an authorized recipient if the batch is neither expired nor recalled; emits `DrugTransferred`. |
| `recallDrug(string)` | `public` | Manufacturer-only function permanently flagging a batch as recalled (`recalled = true`) and emitting `DrugRecalled`. |
| `getDrug(string)` | `public view` | Returns complete metadata and recall status for a given batch number. |
| `getDrugHistory(string)` | `public view` | Returns the ordered array of addresses representing the full chain of custody. |
| `isDrugExpired(string)` | `public view` | Returns `true` if `block.timestamp >= expiryDate`. |
| `isDrugRecalled(string)` | `public view` | Returns `true` if the batch has been recalled by the manufacturer. |

---

## 4. Testing & Verification (Remix IDE)

All test cases were executed on the **Remix VM (Cancun)** environment using compiler version `0.8.34` (compatible with `^0.8.20`) and the following test accounts:
* **Manufacturer (Account 1):** `0x5B38Da6a701c568545dCfcB03FcB875f56beddC4`
* **Distributor (Account 2):** `0xAb8483F64d9C6d1EcF9b849Ae677dD3315835cb2`
* **Pharmacy (Account 3):** `0x4B20993Bc481177ec7E8f571ceCaE8A9e22C02db`
* **Unauthorized Party (Account 4):** `0x78731D3Ca6b7E34aC0F824c42a7cC18A495cabaB`

### Test Case 1: Contract Deployment & Manufacturer Initialization
* **Action:** Deployed `DrugSupplyChain.sol` using Account 1.
* **Result:** Transaction succeeded (`status: 1`), deploying the contract at `0xd9145CCE52D386f254917e481e844e9943F39138` with Account 1 initialized as the `manufacturer`.

![Contract Deployment](./screenshots/01_contract_deployment.png)

### Test Case 2: Participant Authorization
* **Action:** Called `authorizeParticipant` from Account 1 to whitelist Account 2 (Distributor) and Account 3 (Pharmacy), then queried `authorizedParticipants`.
* **Result:** `authorizedParticipants(0x4B20993Bc481177ec7E8f571ceCaE8A9e22C02db)` returned `true`.

![Authorize Participants](./screenshots/02_authorize_participants.png)

### Test Case 3: Batch Registration & End-to-End Custody Transfer
* **Action:** Registered `BATCH 002` (`Paracetamol 500mg`, quantity `500`, expiry `1893456000`), transferred custody from Account 1 to Account 2, and subsequently from Account 2 to Account 3.
* **Result:** Calling `getDrugHistory("BATCH 002")` returned the complete 3-stage custody array `[Account 1, Account 2, Account 3]`.

![Transfer and Custody History](./screenshots/03_transfer_and_history.png)

### Test Case 4: Drug Recall & Transfer Prevention
* **Action:** Registered `BATCH 001` (`Amoxicillin 500mg`), executed `recallDrug("BATCH 001")` as Account 1, and attempted `transferDrug("BATCH 001", Account 2)`.
* **Result:** Registration and recall succeeded, while the subsequent transfer reverted with `"Drug has been recalled"`, proving recalled pharmaceuticals cannot be distributed further.

![Recall Blocks Transfer](./screenshots/04_recall_blocks_transfer.png)

### Test Case 5: Unauthorized Access Control Enforcement
* **Action:** Switched active caller to Account 4 (`0x787...cabaB`) and attempted to invoke `registerDrug("Ibuprofen", "BATCH 003", 100, 1893456000)`.
* **Result:** Transaction reverted with `"Only manufacturer"`, confirming strict role-based access enforcement.

![Unauthorized Access Revert](./screenshots/05_unauthorized_access_revert.png)

---

## 5. Security Analysis & Limitations
* **Security Controls:** Input validation via `require` statements prevents empty strings, zero-address assignments, duplicate batch IDs, self-transfers, unauthorized registrations, and transfers of recalled or expired batches.
* **Known Limitations:** The contract currently supports a single immutable `manufacturer` address without role-transfer capability, tracks whole-batch custody rather than fractional quantity splits, and relies on an unbounded `drugHistory` array whose gas cost grows linearly with each transfer.