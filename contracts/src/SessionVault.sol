// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @title SessionVault
/// @notice A user-funded budget that an AI agent (or any delegated key) can spend inside
///         hard on-chain limits. The user keeps the money; the agent only gets a narrow
///         permission to move it.
///
///         A session is scoped by:
///           - one agent address
///           - a per-payment cap
///           - a per-day cap
///           - a lifetime cap
///           - an expiry timestamp
///           - an optional recipient allowlist
///
///         The owner can pause, re-cap, extend or revoke a session at any time. Revoking
///         never takes the money back from the owner: the remaining balance stays in the
///         vault and can be withdrawn or re-assigned to a new session.
///
/// @dev Only standard ERC-20 tokens are supported (tUSD8 is one). Fee-on-transfer tokens
///      would break the 1:1 deposit accounting.
contract SessionVault is ReentrancyGuard {
    using SafeERC20 for IERC20;

    struct Session {
        address owner;
        address agent;
        uint256 perPaymentCap;
        uint256 dailyCap;
        uint256 totalCap;
        uint256 spentToday;
        uint256 spentTotal;
        uint256 day;
        uint256 expiresAt;
        bool allowAnyRecipient;
        bool active;
        bool paused;
    }

    IERC20 public immutable token;
    uint256 public sessionCount;

    mapping(address owner => uint256 amount) public balanceOf;
    mapping(uint256 sessionId => Session) private _sessions;
    mapping(uint256 sessionId => mapping(address recipient => bool)) private _allowedRecipient;

    event Deposited(address indexed owner, uint256 amount);
    event Withdrawn(address indexed owner, uint256 amount);
    event SessionCreated(
        uint256 indexed sessionId,
        address indexed owner,
        address indexed agent,
        uint256 perPaymentCap,
        uint256 dailyCap,
        uint256 totalCap,
        uint256 expiresAt,
        bool allowAnyRecipient
    );
    event SessionUpdated(
        uint256 indexed sessionId,
        uint256 perPaymentCap,
        uint256 dailyCap,
        uint256 totalCap,
        uint256 expiresAt
    );
    event RecipientAllowed(uint256 indexed sessionId, address indexed recipient, bool allowed);
    event SessionPaused(uint256 indexed sessionId, bool paused);
    event SessionRevoked(uint256 indexed sessionId);
    event Drawn(
        uint256 indexed sessionId,
        address indexed agent,
        address indexed recipient,
        uint256 amount,
        string memo
    );

    error ZeroAddress();
    error ZeroAmount();
    error UnknownSession(uint256 sessionId);
    error NotOwner(uint256 sessionId, address caller);
    error NotAgent(uint256 sessionId, address caller);
    error Inactive(uint256 sessionId);
    error Paused(uint256 sessionId);
    error Expired(uint256 sessionId);
    error BadCaps();
    error BadExpiry();
    error NotAllowed(address recipient);
    error OverPerPayment(uint256 amount, uint256 cap);
    error OverDaily(uint256 amount, uint256 remaining);
    error OverTotal(uint256 amount, uint256 remaining);
    error InsufficientVault(uint256 balance, uint256 needed);
    error MemoTooLong();

    constructor(IERC20 token_) {
        if (address(token_) == address(0)) revert ZeroAddress();
        token = token_;
    }

    // ---------------------------------------------------------------------
    // Funding
    // ---------------------------------------------------------------------

    /// @notice Move tUSD8 into the vault. The caller can later create sessions against it.
    function deposit(uint256 amount) external nonReentrant {
        if (amount == 0) revert ZeroAmount();
        balanceOf[msg.sender] += amount;
        emit Deposited(msg.sender, amount);
        token.safeTransferFrom(msg.sender, address(this), amount);
    }

    /// @notice Take back money that is not currently being spent. Active sessions fail
    ///         closed if the balance no longer covers a payment.
    function withdraw(uint256 amount) external nonReentrant {
        if (amount == 0) revert ZeroAmount();
        uint256 balance = balanceOf[msg.sender];
        if (amount > balance) revert InsufficientVault(balance, amount);
        balanceOf[msg.sender] = balance - amount;
        emit Withdrawn(msg.sender, amount);
        token.safeTransfer(msg.sender, amount);
    }

    // ---------------------------------------------------------------------
    // Session management (owner only)
    // ---------------------------------------------------------------------

    /// @notice Create a bounded spending permission for one agent.
    /// @dev `totalCap` must be covered by the owner's current vault balance. Several
    ///      sessions may share the same balance; the real limit is always the lesser of
    ///      the session caps and the vault balance.
    function createSession(
        address agent,
        uint256 perPaymentCap,
        uint256 dailyCap,
        uint256 totalCap,
        uint256 expiresAt,
        bool allowAnyRecipient
    ) external returns (uint256 sessionId) {
        if (agent == address(0)) revert ZeroAddress();
        if (perPaymentCap == 0 || dailyCap < perPaymentCap || totalCap < perPaymentCap) revert BadCaps();
        if (expiresAt <= block.timestamp) revert BadExpiry();
        uint256 balance = balanceOf[msg.sender];
        if (totalCap > balance) revert InsufficientVault(balance, totalCap);

        sessionId = ++sessionCount;
        Session storage s = _sessions[sessionId];
        s.owner = msg.sender;
        s.agent = agent;
        s.perPaymentCap = perPaymentCap;
        s.dailyCap = dailyCap;
        s.totalCap = totalCap;
        s.day = block.timestamp / 1 days;
        s.expiresAt = expiresAt;
        s.allowAnyRecipient = allowAnyRecipient;
        s.active = true;

        emit SessionCreated(
            sessionId, msg.sender, agent, perPaymentCap, dailyCap, totalCap, expiresAt, allowAnyRecipient
        );
    }

    /// @notice Change caps or expiry without resetting what the agent has already spent.
    /// @dev The lifetime cap can never be set below `spentTotal`.
    function updateSession(
        uint256 sessionId,
        uint256 perPaymentCap,
        uint256 dailyCap,
        uint256 totalCap,
        uint256 expiresAt
    ) external {
        Session storage s = _requireOwner(sessionId);
        if (perPaymentCap == 0 || dailyCap < perPaymentCap || totalCap < perPaymentCap) revert BadCaps();
        if (expiresAt <= block.timestamp) revert BadExpiry();
        if (totalCap < s.spentTotal) revert BadCaps();
        s.perPaymentCap = perPaymentCap;
        s.dailyCap = dailyCap;
        s.totalCap = totalCap;
        s.expiresAt = expiresAt;
        emit SessionUpdated(sessionId, perPaymentCap, dailyCap, totalCap, expiresAt);
    }

    /// @notice Add or remove one recipient from the session allowlist.
    function setRecipient(uint256 sessionId, address recipient, bool allowed) external {
        Session storage s = _requireOwner(sessionId);
        if (!s.active) revert Inactive(sessionId);
        if (recipient == address(0)) revert ZeroAddress();
        _allowedRecipient[sessionId][recipient] = allowed;
        emit RecipientAllowed(sessionId, recipient, allowed);
    }

    /// @notice Switch a session between "any recipient" and allowlist-only.
    function setAllowAnyRecipient(uint256 sessionId, bool allowAny) external {
        Session storage s = _requireOwner(sessionId);
        if (!s.active) revert Inactive(sessionId);
        s.allowAnyRecipient = allowAny;
        emit SessionUpdated(sessionId, s.perPaymentCap, s.dailyCap, s.totalCap, s.expiresAt);
    }

    /// @notice Temporarily stop an agent without deleting the session.
    function pauseSession(uint256 sessionId, bool paused) external {
        Session storage s = _requireOwner(sessionId);
        if (!s.active) revert Inactive(sessionId);
        s.paused = paused;
        emit SessionPaused(sessionId, paused);
    }

    /// @notice Permanently disable a session. The owner's balance is not moved.
    function revokeSession(uint256 sessionId) external {
        Session storage s = _requireOwner(sessionId);
        if (!s.active) revert Inactive(sessionId);
        s.active = false;
        emit SessionRevoked(sessionId);
    }

    // ---------------------------------------------------------------------
    // Spending (agent)
    // ---------------------------------------------------------------------

    /// @notice Pay a recipient from the session's budget.
    /// @param memo Short human-readable note (max 140 bytes) for the activity feed.
    function pay(uint256 sessionId, address recipient, uint256 amount, string calldata memo)
        external
        nonReentrant
    {
        Session storage s = _sessions[sessionId];
        if (s.owner == address(0)) revert UnknownSession(sessionId);
        if (msg.sender != s.agent) revert NotAgent(sessionId, msg.sender);
        if (!s.active) revert Inactive(sessionId);
        if (s.paused) revert Paused(sessionId);
        if (block.timestamp >= s.expiresAt) revert Expired(sessionId);
        if (recipient == address(0)) revert ZeroAddress();
        if (amount == 0) revert ZeroAmount();
        if (!s.allowAnyRecipient && !_allowedRecipient[sessionId][recipient]) revert NotAllowed(recipient);
        if (amount > s.perPaymentCap) revert OverPerPayment(amount, s.perPaymentCap);
        if (bytes(memo).length > 140) revert MemoTooLong();

        uint256 today = block.timestamp / 1 days;
        if (today != s.day) {
            s.day = today;
            s.spentToday = 0;
        }

        uint256 dailyRemaining = s.dailyCap - s.spentToday;
        if (amount > dailyRemaining) revert OverDaily(amount, dailyRemaining);
        uint256 totalRemaining = s.totalCap - s.spentTotal;
        if (amount > totalRemaining) revert OverTotal(amount, totalRemaining);

        uint256 vaultBalance = balanceOf[s.owner];
        if (amount > vaultBalance) revert InsufficientVault(vaultBalance, amount);

        s.spentToday += amount;
        s.spentTotal += amount;
        balanceOf[s.owner] = vaultBalance - amount;

        emit Drawn(sessionId, msg.sender, recipient, amount, memo);
        token.safeTransfer(recipient, amount);
    }

    // ---------------------------------------------------------------------
    // Views
    // ---------------------------------------------------------------------

    function sessionOf(uint256 sessionId) external view returns (Session memory) {
        if (_sessions[sessionId].owner == address(0)) revert UnknownSession(sessionId);
        return _sessions[sessionId];
    }

    function isRecipientAllowed(uint256 sessionId, address recipient) external view returns (bool) {
        return _sessions[sessionId].allowAnyRecipient || _allowedRecipient[sessionId][recipient];
    }

    function remainingToday(uint256 sessionId) external view returns (uint256) {
        Session storage s = _sessions[sessionId];
        if (s.owner == address(0)) revert UnknownSession(sessionId);
        if (block.timestamp / 1 days != s.day) return s.dailyCap;
        return s.dailyCap - s.spentToday;
    }

    function remainingTotal(uint256 sessionId) external view returns (uint256) {
        Session storage s = _sessions[sessionId];
        if (s.owner == address(0)) revert UnknownSession(sessionId);
        return s.totalCap - s.spentTotal;
    }

    // ---------------------------------------------------------------------
    // Internals
    // ---------------------------------------------------------------------

    function _requireOwner(uint256 sessionId) private view returns (Session storage s) {
        s = _sessions[sessionId];
        if (s.owner == address(0)) revert UnknownSession(sessionId);
        if (s.owner != msg.sender) revert NotOwner(sessionId, msg.sender);
    }
}
