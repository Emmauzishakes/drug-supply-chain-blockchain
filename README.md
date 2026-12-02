Drug Supply Ledger & Merkle Tree Verification
This repository contains the smart contract code, Merkle tree proof generation scripts, and documentation for our Drug Supply Ledger project. The contract allows manufacturers to register drug batches with an on-chain Merkle root, verify individual drug unit serial numbers, manage authorized participants, transfer custody across the supply chain, and execute batch recalls.

📁 Repository Structure
DrugSupplyChain.sol — The main Solidity smart contract handling batch registration, custody transfers, recalls, and Merkle proof verification (serialsMerkleRoot & participantsMerkleRoot).

generateProof.mjs — Node.js script that computes keccak256 leaf hashes, sorted-pair parent hashes (a < b), the Merkle root, and sample proof arrays for testing.

package.json & package-lock.json — Node.js dependency files (requires ethers).

drug_supply_chain_documentation.md — Extended project notes and documentation.

screenshots/ — Verification screenshots from testing sessions.

🚀 Quick Start Guide
Prerequisites
Node.js (v18 or newer installed locally)

Web Browser with access to Remix IDE

Step 1: Clone the Repository & Install Dependencies
Open your terminal or command prompt and run:

Bash
# Clone the repository
git clone <YOUR-GITHUB-REPOSITORY-URL>
cd <REPOSITORY-FOLDER-NAME>

# Install required Node packages (ethers)
npm install
Step 2: Generate the Merkle Root & Proof Off-Chain
Run the proof generator script in your terminal:

Bash
node generateProof.mjs
Expected Terminal Output:

Plaintext
BATCH NUMBER: BATCH-101
MERKLE ROOT: 0x... (32-byte hash)
PROOF FOR SN-002: ["0x...","0x..."]
📌 Important: Keep your terminal open or copy down both the MERKLE ROOT string and the PROOF FOR SN-002 array (including quotes and square brackets).

🧪 Testing the Smart Contract in Remix
1. Load & Compile the Contract
Go to remix.ethereum.org.

Create a new file in the File Explorer named DrugSupplyChain.sol and paste the code from this repository.

Open the Solidity Compiler tab (left sidebar), select compiler version 0.8.20 (or newer), and click Compile DrugSupplyChain.sol. Ensure a green check mark appears.

2. Deploy the Contract
Go to the Deploy & Run Transactions tab.

Set Environment to Remix VM.

Under ACCOUNT, select Account 1 (0x5B38...eddC4). This account will act as the Manufacturer.

Select DrugSupplyChain in the Contract dropdown and click Deploy.

3. Step-by-Step Test Workflow
A. Register a Drug Batch with the Merkle Root
Expand your deployed contract under Deployed Contracts, open registerDrug, and fill in:

_drugName: "Paracetamol 500mg"

_batchNumber: "BATCH-101"

_quantity: 4

_expiryDate: 1800000000 (Future Unix timestamp)

_serialsMerkleRoot: Paste the MERKLE ROOT (0x...) generated from Step 2.

Click transact. Calling getDrug with "BATCH-101" will now show exists: true, currentHolder: Account 1, and your saved serialsMerkleRoot.

B. Verify Drug Unit Serials (verifyBatchSerial)
Open verifyBatchSerial (blue button) and test the following:

Valid Serial Test:

_batchNumber: "BATCH-101"

_serialNumber: "SN-002"

_proof: Paste the exact PROOF FOR SN-002 array (e.g., ["0x123...","0x456..."]).

Result: Returns true ✅

Fake Serial Test:

Change _serialNumber to "SN-999" keeping the same proof.

Result: Returns false ❌

C. Authorize a Distributor & Transfer Custody
Copy Account 2's address (0xAb84...5cb2) from the Remix ACCOUNT dropdown.

Switch the ACCOUNT dropdown back to Account 1 (Manufacturer).

Open authorizeParticipant, paste Account 2's address into _participant, and click transact.

Open transferDrug and fill in:

_batchNumber: "BATCH-101"

_recipient: Paste Account 2's address.

_recipientProof: [] (Empty array, since Account 2 was authorized directly).

Click transact.

Verify State:

Call getDrug("BATCH-101") 
→
→ currentHolder is now Account 2.

Call getDrugHistory("BATCH-101") 
→
→ Returns [Account 1, Account 2].

D. Test Drug Recall Enforcement
As Account 1 (Manufacturer), call recallDrug("BATCH-101").

Call isDrugRecalled("BATCH-101") 
→
→ Returns true.

Attempt to call transferDrug again for "BATCH-101".

Result: Transaction reverts with error "Drug has been recalled" 🛑.

Switch to Account 2 and attempt to call recallDrug("BATCH-101").

Result: Transaction reverts with error "Only manufacturer" 🛑.

🛠️ Key Technical Details
Merkle Tree Construction: Uses keccak256 hashing with sorted child ordering (a < b ? hash(a, b) : hash(b, a)), matching OpenZeppelin standard practices to prevent left/right ordering ambiguities in proofs.

On-Chain Efficiency: Instead of storing thousands of unit serial numbers in expensive Solidity mappings, only a single 32-byte bytes32 Merkle root is kept in contract storage per batch.
