// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

contract VehicleRegistry {
    address public RTA;
    address public Manufacturer;
    address public Dealer;

    struct Vehicle {
        string vin;
        string model;
        string color;
        uint256 timestamp;      
        address currentOwner;
        bool isRegistered;
        
        bool transferPending;
        address pendingBuyer;
        
        bool signedByManufacturer;
        bool signedByDealer;
        bool signedByRTA;
    }

    mapping(string => Vehicle) public vehicles;

    event VehicleRegistered(string vin, address owner);
    event TransferInitiated(string vin, address from, address to);
    event SignedByAuthority(string vin, address authority);
    event TransferFinalized(string vin, address newOwner);

    constructor(address _manufacturer, address _dealer) {
        RTA = msg.sender;       
        Manufacturer = _manufacturer; 
        Dealer = _dealer;      
    }

    //Registration
    function registerNewVehicle(
        string memory _vin, 
        string memory _model, 
        string memory _color,
        address _firstOwner
    ) public {
        require(msg.sender == Manufacturer, "Only Manufacturer can create genesis block");
        require(!vehicles[_vin].isRegistered, "Vehicle already exists");

        vehicles[_vin] = Vehicle({
            vin: _vin,
            model: _model,
            color: _color,
            timestamp: block.timestamp,
            currentOwner: _firstOwner,
            isRegistered: true,
            transferPending: false,
            pendingBuyer: address(0),
            signedByManufacturer: false,
            signedByDealer: false,
            signedByRTA: false
        });

        emit VehicleRegistered(_vin, _firstOwner);
    }

    function initiateTransfer(string memory _vin, address _buyer) public {
        require(vehicles[_vin].currentOwner == msg.sender, "Not the owner");
        require(!vehicles[_vin].transferPending, "Transfer already pending");
        
        vehicles[_vin].transferPending = true;
        vehicles[_vin].pendingBuyer = _buyer;
        
        vehicles[_vin].signedByManufacturer = false;
        vehicles[_vin].signedByDealer = false;
        vehicles[_vin].signedByRTA = false;

        emit TransferInitiated(_vin, msg.sender, _buyer);
    }

    // triple check
    function signTransaction(string memory _vin) public {
        require(vehicles[_vin].transferPending, "No pending transfer");
        
    
        if (msg.sender == Manufacturer) {
            vehicles[_vin].signedByManufacturer = true;
        } else if (msg.sender == Dealer) {
            vehicles[_vin].signedByDealer = true;
        } else if (msg.sender == RTA) {
            vehicles[_vin].signedByRTA = true;
        } else {
            revert("Not an Authorized Peer");
        }

        emit SignedByAuthority(_vin, msg.sender);

        if (vehicles[_vin].signedByManufacturer && 
            vehicles[_vin].signedByDealer && 
            vehicles[_vin].signedByRTA) {
            _finalizeTransfer(_vin);
        }
    }

    function _finalizeTransfer(string memory _vin) internal {
        address newOwner = vehicles[_vin].pendingBuyer;
        vehicles[_vin].currentOwner = newOwner;
        vehicles[_vin].transferPending = false;
        vehicles[_vin].pendingBuyer = address(0);
        
        emit TransferFinalized(_vin, newOwner);
    }
}