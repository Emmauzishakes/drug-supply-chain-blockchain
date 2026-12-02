# Drug Supply Ledger & Merkle Tree Verification

This repository contains the smart contract code, Merkle tree proof generation scripts, and documentation for our **Drug Supply Ledger** project. Manufacturers can register drug batches with an on-chain Merkle root, verify individual drug unit serial numbers, authorize supply-chain participants, transfer batch custody, and trigger batch recalls.

---

## Repository Structure

| File / Folder | Purpose |
| :--- | :--- |
| `DrugSupplyChain.sol` | Solidity smart contract for batch registration, custody transfers, recalls, and Merkle proof verification (`serialsMerkleRoot` & `participantsMerkleRoot`) |
| `generateProof.mjs` | Node.js script that computes `keccak256` leaf hashes, sorted-pair parent hashes (`a < b`), the Merkle root, and sample proof arrays |
| `package.json` & `package-lock.json` | Node.js dependency configuration (includes `ethers`) |
| `drug_supply_chain_documentation.md` | Additional project documentation and notes |
| `screenshots/` | Reference screenshots from testing |

---

## Prerequisites

* **Node.js** (`v18` or newer) installed locally
* **Browser** with access to [Remix IDE](https://remix.ethereum.org)

---

## Step 1: Clone the Repository & Install Dependencies

```bash
git clone <YOUR-GITHUB-REPOSITORY-URL>
cd <REPOSITORY-FOLDER-NAME>
npm install
```

---

## Step 2: Generate the Merkle Root & Proof Off-Chain

Run the proof generator script:

```bash
node generateProof.mjs
```

Example output:

```text
BATCH NUMBER: BATCH-101
MERKLE ROOT: 0x...
PROOF FOR SN-002: ["0x...","0x..."]
```

> **Note:** Copy both the **MERKLE ROOT** (`0x...`) and the **PROOF FOR SN-002** array (`["0x...","0x..."]`, including quotes and square brackets with no spaces).

---

## Step 3: Compile & Deploy in Remix

1. Open [remix.ethereum.org](https://remix.ethereum.org).
2. In the **File Explorer**, create `DrugSupplyChain.sol` and paste the contract code from this repository.
3. Open the **Solidity Compiler** tab, choose compiler version **`0.8.20`** or newer, and click **Compile DrugSupplyChain.sol** (wait for the green check mark).
4. Open **Deploy & Run Transactions**, keep **Environment** on **Remix VM**, select **Account 1** (`0x5B38...eddC4`) as the **manufacturer**, select `DrugSupplyChain`, and click **Deploy**.

---

## Step 4: Test the Contract Workflow

### A. Register a Batch with the Merkle Root
Expand your deployed contract under **Deployed Contracts**, open `registerDrug`, enter:
* `_drugName`: `"Paracetamol 500mg"`
* `_batchNumber`: `"BATCH-101"`
* `_quantity`: `4`
* `_expiryDate`: `1800000000`
* `_serialsMerkleRoot`: Paste the **MERKLE ROOT** from Step 2

Click **transact**, then call `getDrug` with `"BATCH-101"` to confirm `exists: true`, `currentHolder` = Account 1, and your saved `serialsMerkleRoot`.

### B. Verify Serial Numbers (`verifyBatchSerial`)
* **Valid serial:** Call `verifyBatchSerial` with `"BATCH-101"`, `"SN-002"`, and the **PROOF FOR SN-002** array $\rightarrow$ returns **`true`**.
* **Invalid serial:** Call `verifyBatchSerial` with `"BATCH-101"`, `"SN-999"`, and the same proof $\rightarrow$ returns **`false`**.

### C. Authorize a Participant & Transfer Custody
1. Copy **Account 2's** address (`0xAb84...5cb2`) from the **ACCOUNT** dropdown.
2. Switch **ACCOUNT** back to **Account 1** (manufacturer).
3. Call `authorizeParticipant` with Account 2's address.
4. Call `transferDrug` with:
   * `_batchNumber`: `"BATCH-101"`
   * `_recipient`: Account 2's address
   * `_recipientProof`: `[]`
5. Call `getDrug("BATCH-101")` (`currentHolder` is now Account 2) and `getDrugHistory("BATCH-101")` (returns `[Account 1, Account 2]`).

### D. Test Recall & Access Control
1. As **Account 1**, call `recallDrug("BATCH-101")`, then call `isDrugRecalled("BATCH-101")` $\rightarrow$ returns **`true`**.
2. Try calling `transferDrug` again for `"BATCH-101"` $\rightarrow$ reverts with `"Drug has been recalled"`.
3. Switch to **Account 2** and try calling `recallDrug("BATCH-101")` $\rightarrow$ reverts with `"Only manufacturer"`.

---

## Technical Notes

* **Sorted Pair Hashing:** Child hashes are ordered lexicographically (`a < b ? keccak256(a, b) : keccak256(b, a)`), matching OpenZeppelin's convention so proofs do not require left/right direction flags.
* **Storage Efficiency:** Instead of storing every unit serial number on-chain, each batch stores a single 32-byte `serialsMerkleRoot` while full lists stay off-chain.
