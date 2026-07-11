// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract LiteMultisig {
    error EmptyOwners();
    error ZeroAddress();
    error InvalidThreshold(uint256 threshold, uint256 ownerCount);
    error DuplicateOwner(address owner);

    event OwnerAdded(address indexed owner);

    mapping(address => bool) private _isOwner;
    address[] private _owners;
    uint256 public immutable threshold;

    constructor(address[] memory owners_, uint256 threshold_) {
        if (owners_.length == 0) revert EmptyOwners();
        if (threshold_ == 0 || threshold_ > owners_.length) {
            revert InvalidThreshold(threshold_, owners_.length);
        }

        for (uint256 i = 0; i < owners_.length; i++) {
            address owner = owners_[i];
            if (owner == address(0)) revert ZeroAddress();
            if (_isOwner[owner]) revert DuplicateOwner(owner);
            _isOwner[owner] = true;
            _owners.push(owner);
            emit OwnerAdded(owner);
        }

        threshold = threshold_;
    }

    function ownerCount() external view returns (uint256) {
        return _owners.length;
    }
}
