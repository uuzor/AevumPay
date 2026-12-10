// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title AevumNames
/// @notice Human-readable payment handles for Aevum Pay.
///
///         A handle is an ERC-721. The token id is `uint256(keccak256(bytes(name)))`,
///         so resolving a name is one storage read and names are transferable like any
///         other token. Each address may point at one "primary" name for reverse
///         resolution; that pointer follows transfers and is cleared on release.
///
///         Rules:
///           - lowercase ASCII only: a-z, 0-9, hyphen
///           - 3 to 20 characters
///           - no leading, trailing or doubled hyphen
///           - a small reserved list can be blocked by the owner
///
///         Names are claimed for free on testnet. There is no expiry: a name stays with
///         its owner until it is released or transferred. That keeps the UX simple, at
///         the cost of squatting; production should add a fee or renewal.
contract AevumNames is ERC721, Ownable {
    uint256 public constant MIN_LENGTH = 3;
    uint256 public constant MAX_LENGTH = 20;

    mapping(uint256 tokenId => string) private _names;
    mapping(address owner => string) private _primaryName;
    mapping(address owner => bool) private _hasPrimary;
    mapping(bytes32 nameHash => bool) private _reserved;

    event NameClaimed(string name, address indexed owner, uint256 indexed tokenId);
    event NameReleased(string name, address indexed owner, uint256 indexed tokenId);
    event PrimaryNameSet(address indexed owner, string name);
    event NameReserved(string name, bool reserved);

    error InvalidName(string name);
    error NameTaken(string name);
    error NameReservedError(string name);
    error NotNameOwner(string name, address caller);
    error ZeroAddress();

    constructor() ERC721("Aevum Handles", "AEVUM") Ownable(msg.sender) {}

    // ---------------------------------------------------------------------
    // Claim / release
    // ---------------------------------------------------------------------

    /// @notice Claim a handle and mint it to the caller.
    function claim(string calldata name) external returns (uint256 tokenId) {
        if (!isValidName(name)) revert InvalidName(name);
        bytes32 key = keccak256(bytes(name));
        if (_reserved[key]) revert NameReservedError(name);
        tokenId = uint256(key);
        if (_ownerOf(tokenId) != address(0)) revert NameTaken(name);

        _names[tokenId] = name;
        _safeMint(msg.sender, tokenId);
        emit NameClaimed(name, msg.sender, tokenId);
    }

    /// @notice Give a name back. The token is burned and the name becomes claimable again.
    function release(string calldata name) external {
        uint256 tokenId = idOf(name);
        if (ownerOf(tokenId) != msg.sender) revert NotNameOwner(name, msg.sender);
        _burn(tokenId);
        delete _names[tokenId];
        emit NameReleased(name, msg.sender, tokenId);
    }

    /// @notice Choose which of the caller's names reverse-resolves to them.
    function setPrimary(string calldata name) external {
        uint256 tokenId = idOf(name);
        if (ownerOf(tokenId) != msg.sender) revert NotNameOwner(name, msg.sender);
        _primaryName[msg.sender] = name;
        _hasPrimary[msg.sender] = true;
        emit PrimaryNameSet(msg.sender, name);
    }

    // ---------------------------------------------------------------------
    // Resolution
    // ---------------------------------------------------------------------

    /// @notice Address that owns `name`, or address(0) if it is unclaimed.
    function resolve(string calldata name) external view returns (address) {
        if (!isValidName(name)) return address(0);
        return _ownerOf(idOf(name));
    }

    /// @notice The address's chosen primary name, or an empty string.
    function reverse(address owner) external view returns (string memory) {
        if (!_hasPrimary[owner]) return "";
        return _primaryName[owner];
    }

    /// @notice The token id for a name. Does not check whether the name is claimed.
    function idOf(string memory name) public pure returns (uint256) {
        return uint256(keccak256(bytes(name)));
    }

    /// @notice The name stored for a token id, or an empty string if it was released.
    function nameOfToken(uint256 tokenId) external view returns (string memory) {
        return _names[tokenId];
    }

    // ---------------------------------------------------------------------
    // Validation
    // ---------------------------------------------------------------------

    /// @notice Lowercase ASCII, 3-20 chars, a-z/0-9/hyphen, no leading/trailing/doubled hyphen.
    function isValidName(string memory name) public pure returns (bool) {
        bytes memory b = bytes(name);
        if (b.length < MIN_LENGTH || b.length > MAX_LENGTH) return false;
        for (uint256 i = 0; i < b.length; i++) {
            bytes1 c = b[i];
            bool alnum = (c >= "a" && c <= "z") || (c >= "0" && c <= "9");
            if (!alnum && c != "-") return false;
            if (c == "-") {
                if (i == 0 || i == b.length - 1) return false;
                if (b[i - 1] == "-") return false;
            }
        }
        return true;
    }

    // ---------------------------------------------------------------------
    // Reserved names (owner)
    // ---------------------------------------------------------------------

    function reserve(string calldata name) external onlyOwner {
        _reserved[keccak256(bytes(name))] = true;
        emit NameReserved(name, true);
    }

    function unreserve(string calldata name) external onlyOwner {
        _reserved[keccak256(bytes(name))] = false;
        emit NameReserved(name, false);
    }

    function isReserved(string calldata name) external view returns (bool) {
        return _reserved[keccak256(bytes(name))];
    }

    // ---------------------------------------------------------------------
    // ERC-721 hooks
    // ---------------------------------------------------------------------

    /// @dev Keep reverse resolution consistent through mint, transfer and burn.
    function _update(address to, uint256 tokenId, address auth) internal override returns (address from) {
        from = super._update(to, tokenId, auth);

        if (from != address(0) && _hasPrimary[from]) {
            if (keccak256(bytes(_primaryName[from])) == keccak256(bytes(_names[tokenId]))) {
                delete _primaryName[from];
                _hasPrimary[from] = false;
            }
        }

        if (to != address(0) && !_hasPrimary[to]) {
            _primaryName[to] = _names[tokenId];
            _hasPrimary[to] = true;
        }
    }
}
