import { keccak256, toUtf8Bytes, concat } from "ethers";

// Matches hashPair in DrugSupplyChain.sol (sorted pair hashing)
function hashPair(a, b) {
  return a.toLowerCase() < b.toLowerCase()
    ? keccak256(concat([a, b]))
    : keccak256(concat([b, a]));
}

// Matches computeSerialLeaf in DrugSupplyChain.sol
function serialLeaf(batchNumber, serialNumber) {
  return keccak256(toUtf8Bytes(`${batchNumber}|${serialNumber}`));
}

const batchNumber = "BATCH-101";
const serials = ["SN-001", "SN-002", "SN-003", "SN-004"];

// Step A: Hash each serial number into a bottom-level leaf hash
const leaves = serials.map((s) => serialLeaf(batchNumber, s));

// Step B: Hash pairs together (Level 1)
const pair01 = hashPair(leaves[0], leaves[1]); // Pair for SN-001 & SN-002
const pair23 = hashPair(leaves[2], leaves[3]); // Pair for SN-003 & SN-004

// Step C: Hash top pair to get the Merkle Root
const root = hashPair(pair01, pair23);

// Step D: Build proof for SN-002 (at index 1)
// SN-002 needs its sibling (leaf SN-001) and the opposite pair (pair23)
const proofSN002 = [leaves[0], pair23];

console.log("==========================================");
console.log("BATCH NUMBER:", batchNumber);
console.log("------------------------------------------");
console.log("1. MERKLE ROOT (Paste into registerDrug):");
console.log(root);
console.log("------------------------------------------");
console.log("2. PROOF FOR SN-002 (Paste into verifyBatchSerial):");
console.log(JSON.stringify(proofSN002));
console.log("==========================================");