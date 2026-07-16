// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Lite Multisig
/// @notice M-of-N confirmation wallet for small teams.
/// @dev Owners are fixed at deployment; proposals live in mappings.
contract LiteMultisig {
    struct Transaction {
        address to;
        uint256 value;
        bytes data;
        uint256 confirmations;
        bool executed;
    }

    error EmptyOwners();
    error ZeroAddress();
    error InvalidThreshold(uint256 threshold, uint256 ownerCount);
    error DuplicateOwner(address owner);
    error NotOwner(address caller);
    error UnknownTransaction(uint256 txId);
    error AlreadyConfirmed(uint256 txId, address owner);
    error AlreadyExecuted(uint256 txId);
    error InsufficientConfirmations(uint256 txId, uint256 have, uint256 need);
    error CallFailed(uint256 txId, bytes reason);
    error ReentrantCall();

    event OwnerAdded(address indexed owner);
    event Deposited(address indexed sender, uint256 amount);
    event Submitted(uint256 indexed txId, address indexed proposer, address indexed to, uint256 value, bytes data);
    event Confirmed(uint256 indexed txId, address indexed owner, uint256 confirmations);
    event Executed(uint256 indexed txId, address indexed executor, bytes returnData);

    mapping(address => bool) private _isOwner;
    mapping(uint256 => Transaction) private _transactions;
    mapping(uint256 => mapping(address => bool)) private _confirmations;
    address[] private _owners;

    uint256 public immutable threshold;
    uint256 public transactionCount;
    uint256 private _entered;

    modifier onlyOwner() {
        if (!_isOwner[msg.sender]) revert NotOwner(msg.sender);
        _;
    }

    modifier nonReentrant() {
        if (_entered == 1) revert ReentrantCall();
        _entered = 1;
        _;
        _entered = 0;
    }

    /// @notice Deploy with a fixed owner set and confirmation threshold.
    /// @param owners_ Addresses allowed to submit, confirm, and execute.
    /// @param threshold_ Number of confirmations required to execute.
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

    /// @notice Accept native token deposits from any address.
    receive() external payable {
        emit Deposited(msg.sender, msg.value);
    }

    /// @notice Create a transfer proposal.
    /// @param to Destination address.
    /// @param value Native token amount.
    /// @param data Optional calldata for contract calls.
    /// @return txId Proposal identifier.
    function submit(address to, uint256 value, bytes calldata data) external onlyOwner returns (uint256 txId) {
        if (to == address(0)) revert ZeroAddress();
        txId = transactionCount;
        transactionCount = txId + 1;
        _transactions[txId] = Transaction({
            to: to,
            value: value,
            data: data,
            confirmations: 0,
            executed: false
        });
        emit Submitted(txId, msg.sender, to, value, data);
    }

    /// @notice Confirm a pending proposal.
    /// @param txId Proposal identifier.
    function confirm(uint256 txId) external onlyOwner {
        Transaction storage txn = _getTransaction(txId);
        if (txn.executed) revert AlreadyExecuted(txId);
        if (_confirmations[txId][msg.sender]) revert AlreadyConfirmed(txId, msg.sender);
        _confirmations[txId][msg.sender] = true;
        txn.confirmations += 1;
        emit Confirmed(txId, msg.sender, txn.confirmations);
    }

    /// @notice Execute a proposal once the threshold is met.
    /// @param txId Proposal identifier.
    function execute(uint256 txId) external onlyOwner nonReentrant {
        Transaction storage txn = _getTransaction(txId);
        if (txn.executed) revert AlreadyExecuted(txId);
        if (txn.confirmations < threshold) {
            revert InsufficientConfirmations(txId, txn.confirmations, threshold);
        }
        txn.executed = true;
        (bool ok, bytes memory returnData) = txn.to.call{value: txn.value}(txn.data);
        if (!ok) revert CallFailed(txId, returnData);
        emit Executed(txId, msg.sender, returnData);
    }

    /// @notice Return every owner.
    function getOwners() external view returns (address[] memory) {
        return _owners;
    }

    /// @notice Number of owners.
    function ownerCount() external view returns (uint256) {
        return _owners.length;
    }

    /// @notice Check whether an address can confirm proposals.
    function isOwner(address account) external view returns (bool) {
        return _isOwner[account];
    }

    /// @notice Check whether an owner confirmed a proposal.
    function isConfirmed(uint256 txId, address owner) external view returns (bool) {
        if (txId >= transactionCount) revert UnknownTransaction(txId);
        return _confirmations[txId][owner];
    }

    /// @notice Read one proposal.
    function getTransaction(uint256 txId) external view returns (
        address to,
        uint256 value,
        bytes memory data,
        uint256 confirmations,
        bool executed
    ) {
        Transaction storage txn = _getTransaction(txId);
        return (txn.to, txn.value, txn.data, txn.confirmations, txn.executed);
    }

    /// @notice Read a page of proposals for review or CSV export.
    function getTransactions(uint256 start, uint256 limit) external view returns (
        address[] memory tos,
        uint256[] memory values,
        bytes[] memory datas,
        uint256[] memory confirmations,
        bool[] memory executed
    ) {
        if (start >= transactionCount) {
            return (new address[](0), new uint256[](0), new bytes[](0), new uint256[](0), new bool[](0));
        }

        uint256 remaining = transactionCount - start;
        uint256 count = limit < remaining ? limit : remaining;

        tos = new address[](count);
        values = new uint256[](count);
        datas = new bytes[](count);
        confirmations = new uint256[](count);
        executed = new bool[](count);

        for (uint256 i = 0; i < count; i++) {
            Transaction storage txn = _transactions[start + i];
            tos[i] = txn.to;
            values[i] = txn.value;
            datas[i] = txn.data;
            confirmations[i] = txn.confirmations;
            executed[i] = txn.executed;
        }
    }

    /// @notice Count proposals that have not executed.
    function pendingCount() external view returns (uint256 count) {
        for (uint256 i = 0; i < transactionCount; i++) {
            if (!_transactions[i].executed) count++;
        }
    }

    function _getTransaction(uint256 txId) private view returns (Transaction storage txn) {
        if (txId >= transactionCount) revert UnknownTransaction(txId);
        return _transactions[txId];
    }
}
