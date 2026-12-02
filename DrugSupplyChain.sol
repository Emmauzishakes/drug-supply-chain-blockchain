
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract DrugSupplyChain {

    address public manufacturer;

    struct Drug {
        string drugName;
        string batchNumber;
        address manufacturer;
        address currentHolder;
        uint256 quantity;
        uint256 expiryDate;
        bool exists;
        bool recalled;
    }

    mapping(string => Drug) private drugs;
    mapping(string => bool) public drugExists;

    // Authorized distributors and pharmacies
    mapping(address => bool) public authorizedParticipants;

    // Store the movement history of each batch
    mapping(string => address[]) private drugHistory;

    event DrugRegistered(
        string batchNumber,
        string drugName,
        address manufacturer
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

    // Authorize a distributor or pharmacy
    function authorizeParticipant(address _participant) public {
        require(msg.sender == manufacturer, "Only manufacturer");
        require(_participant != address(0), "Invalid address");

        authorizedParticipants[_participant] = true;

        emit ParticipantAuthorized(_participant);
    }

    // Register a drug batch
    function registerDrug(
        string memory _drugName,
        string memory _batchNumber,
        uint256 _quantity,
        uint256 _expiryDate
    ) public {
        require(msg.sender == manufacturer, "Only manufacturer");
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
            recalled: false
        });

        drugExists[_batchNumber] = true;
        drugHistory[_batchNumber].push(msg.sender);

        emit DrugRegistered(
            _batchNumber,
            _drugName,
            msg.sender
        );
    }

    // Recall a drug batch
    function recallDrug(string memory _batchNumber) public {
        require(msg.sender == manufacturer, "Only manufacturer");
        require(drugExists[_batchNumber], "Drug not found");
        require(!drugs[_batchNumber].recalled, "Already recalled");

        drugs[_batchNumber].recalled = true;

        emit DrugRecalled(
            _batchNumber,
            msg.sender,
            block.timestamp
        );
    }

    // Transfer drug custody to another authorized participant
    function transferDrug(
        string memory _batchNumber,
        address _recipient
    ) public {
        require(drugExists[_batchNumber], "Drug not found");
        require(
            drugs[_batchNumber].currentHolder == msg.sender,
            "Not current holder"
        );
        require(
            authorizedParticipants[_recipient],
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

    // Retrieve drug information, including recall status
    function getDrug(string memory _batchNumber)
        public view returns (
            string memory,
            string memory,
            address,
            address,
            uint256,
            uint256,
            bool,
            bool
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
            d.recalled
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
