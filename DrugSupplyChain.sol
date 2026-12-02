// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract DrugSupplyChain {

    address public manufacturer;

    // Optional Merkle root for an off-chain list of authorized participants
    bytes32 public participantsMerkleRoot;

    struct Drug {
        string drugName;
        string batchNumber;
        address manufacturer;
        address currentHolder;
        uint256 quantity;
        uint256 expiryDate;
        bool exists;
        bool recalled;
        bytes32 serialsMerkleRoot;
    }

    mapping(string => Drug) private drugs;
    mapping(string => bool) public drugExists;

    // Direct allowlist mapping (kept from original contract)
    mapping(address => bool) public authorizedParticipants;

    // Store the movement history of each batch
    mapping(string => address[]) private drugHistory;

    event DrugRegistered(
        string batchNumber,
        string drugName,
        address manufacturer,
        bytes32 serialsMerkleRoot
    );

    event BatchSerialRootUpdated(
        string batchNumber,
        bytes32 newSerialsMerkleRoot
    );

    event ParticipantsMerkleRootUpdated(
        bytes32 newParticipantsMerkleRoot
    );

    event ParticipantAuthorized(address participant);

    event DrugTransferred(
        string batchNumber,
        address from,
        address to,
        uint256 timestamp
    );

    event DrugRecalled(
        string batchNumber,
        address recalledBy,
        uint256 timestamp
    );

    // Contract deployer becomes the manufacturer
    constructor() {
        manufacturer = msg.sender;
        authorizedParticipants[msg.sender] = true;
    }

    modifier onlyManufacturer() {
        require(msg.sender == manufacturer, "Only manufacturer");
        _;
    }

    // --- Merkle Tree Helper Functions ---

    function hashPair(bytes32 a, bytes32 b) public pure returns (bytes32) {
        return a < b
            ? keccak256(abi.encodePacked(a, b))
            : keccak256(abi.encodePacked(b, a));
    }

    function verifyMerkleProof(
        bytes32[] calldata _proof,
        bytes32 _root,
        bytes32 _leaf
    ) public pure returns (bool) {
        if (_root == bytes32(0)) return false;

        bytes32 computedHash = _leaf;
        for (uint256 i = 0; i < _proof.length; i++) {
            computedHash = hashPair(computedHash, _proof[i]);
        }
        return computedHash == _root;
    }

    function computeSerialLeaf(
        string memory _batchNumber,
        string memory _serialNumber
    ) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(_batchNumber, "|", _serialNumber));
    }

    function computeParticipantLeaf(
        address _participant
    ) public pure returns (bytes32) {
        return keccak256(abi.encodePacked(_participant));
    }

    // --- Participant & Allowlist Functions ---

    // Authorize a distributor or pharmacy directly
    function authorizeParticipant(address _participant) public onlyManufacturer {
        require(_participant != address(0), "Invalid address");

        authorizedParticipants[_participant] = true;

        emit ParticipantAuthorized(_participant);
    }

    // Set or update the Merkle root of approved participants
    function setParticipantsMerkleRoot(bytes32 _merkleRoot) public onlyManufacturer {
        participantsMerkleRoot = _merkleRoot;
        emit ParticipantsMerkleRootUpdated(_merkleRoot);
    }

    function isParticipantInMerkleTree(
        address _participant,
        bytes32[] calldata _proof
    ) public view returns (bool) {
        bytes32 leaf = computeParticipantLeaf(_participant);
        return verifyMerkleProof(_proof, participantsMerkleRoot, leaf);
    }

    function isAuthorized(
        address _participant,
        bytes32[] calldata _proof
    ) public view returns (bool) {
        return authorizedParticipants[_participant] ||
            isParticipantInMerkleTree(_participant, _proof);
    }

    // --- Drug Batch Functions ---

    // Register a drug batch (pass bytes32(0) if not setting a serial Merkle root yet)
    function registerDrug(
        string memory _drugName,
        string memory _batchNumber,
        uint256 _quantity,
        uint256 _expiryDate,
        bytes32 _serialsMerkleRoot
    ) public onlyManufacturer {
        require(bytes(_drugName).length > 0, "Drug name required");
        require(bytes(_batchNumber).length > 0, "Batch number required");
        require(!drugExists[_batchNumber], "Batch already exists");
        require(_quantity > 0, "Invalid quantity");
        require(_expiryDate > block.timestamp, "Invalid expiry date");

        drugs[_batchNumber] = Drug({
            drugName: _drugName,
            batchNumber: _batchNumber,
            manufacturer: msg.sender,
            currentHolder: msg.sender,
            quantity: _quantity,
            expiryDate: _expiryDate,
            exists: true,
            recalled: false,
            serialsMerkleRoot: _serialsMerkleRoot
        });

        drugExists[_batchNumber] = true;
        drugHistory[_batchNumber].push(msg.sender);

        emit DrugRegistered(
            _batchNumber,
            _drugName,
            msg.sender,
            _serialsMerkleRoot
        );
    }

    // Set or update the serial Merkle root for an existing batch
    function setBatchSerialRoot(
        string memory _batchNumber,
        bytes32 _serialsMerkleRoot
    ) public onlyManufacturer {
        require(drugExists[_batchNumber], "Drug not found");
        drugs[_batchNumber].serialsMerkleRoot = _serialsMerkleRoot;
        emit BatchSerialRootUpdated(_batchNumber, _serialsMerkleRoot);
    }

    // Verify whether a specific unit serial number belongs to a batch
    function verifyBatchSerial(
        string memory _batchNumber,
        string memory _serialNumber,
        bytes32[] calldata _proof
    ) public view returns (bool) {
        require(drugExists[_batchNumber], "Drug not found");
        bytes32 leaf = computeSerialLeaf(_batchNumber, _serialNumber);
        return verifyMerkleProof(_proof, drugs[_batchNumber].serialsMerkleRoot, leaf);
    }

    // Recall a drug batch
    function recallDrug(string memory _batchNumber) public onlyManufacturer {
        require(drugExists[_batchNumber], "Drug not found");
        require(!drugs[_batchNumber].recalled, "Already recalled");

        drugs[_batchNumber].recalled = true;

        emit DrugRecalled(
            _batchNumber,
            msg.sender,
            block.timestamp
        );
    }

    // Transfer drug custody using either direct authorization or a participant Merkle proof
    function transferDrug(
        string memory _batchNumber,
        address _recipient,
        bytes32[] calldata _recipientProof
    ) public {
        require(drugExists[_batchNumber], "Drug not found");
        require(
            drugs[_batchNumber].currentHolder == msg.sender,
            "Not current holder"
        );
        require(
            isAuthorized(_recipient, _recipientProof),
            "Recipient not authorized"
        );
        require(_recipient != address(0), "Invalid recipient");
        require(_recipient != msg.sender, "Same recipient");
        require(
            drugs[_batchNumber].expiryDate > block.timestamp,
            "Drug expired"
        );
        require(
            !drugs[_batchNumber].recalled,
            "Drug has been recalled"
        );

        address previousHolder = drugs[_batchNumber].currentHolder;

        drugs[_batchNumber].currentHolder = _recipient;
        drugHistory[_batchNumber].push(_recipient);

        emit DrugTransferred(
            _batchNumber,
            previousHolder,
            _recipient,
            block.timestamp
        );
    }

    // Check whether a drug has expired
    function isDrugExpired(
        string memory _batchNumber
    ) public view returns (bool) {
        require(drugExists[_batchNumber], "Drug not found");

        return drugs[_batchNumber].expiryDate <= block.timestamp;
    }

    // Check whether a drug has been recalled
    function isDrugRecalled(
        string memory _batchNumber
    ) public view returns (bool) {
        require(drugExists[_batchNumber], "Drug not found");

        return drugs[_batchNumber].recalled;
    }

    // Retrieve drug information, including recall status and serials Merkle root
    function getDrug(string memory _batchNumber)
        public view returns (
            string memory,
            string memory,
            address,
            address,
            uint256,
            uint256,
            bool,
            bool,
            bytes32
        )
    {
        require(drugExists[_batchNumber], "Drug not found");

        Drug memory d = drugs[_batchNumber];

        return (
            d.drugName,
            d.batchNumber,
            d.manufacturer,
            d.currentHolder,
            d.quantity,
            d.expiryDate,
            d.exists,
            d.recalled,
            d.serialsMerkleRoot
        );
    }

    // Retrieve the drug distribution history
    function getDrugHistory(
        string memory _batchNumber
    ) public view returns (address[] memory) {
        require(drugExists[_batchNumber], "Drug not found");

        return drugHistory[_batchNumber];
    }
}
