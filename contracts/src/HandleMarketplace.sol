// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @title HandleMarketplace
/// @notice Minimal escrow marketplace for `AevumNames` handles.
///
///         Listing escrows the handle NFT in this contract and records a tUSD8 price.
///         Buying pays the seller and moves the NFT in the same transaction; cancelling
///         returns the NFT. Because a handle's ERC-6551 token-bound account is controlled
///         by whoever owns the NFT, buying a handle also buys control of its account and
///         anything held there — buyers should check the account balance before paying.
///
/// @dev Deliberately minimal (v1): no fees, no bids, no expiry. The seller must approve
///      this contract for the token before listing. `buy` uses a plain ERC-721 transfer
///      to the buyer (no receiver hook), so a buyer contract cannot block a sale.
contract HandleMarketplace is ReentrancyGuard {
    using SafeERC20 for IERC20;

    struct Listing {
        address seller;
        uint256 price;
        bool active;
    }

    IERC20 public immutable token;
    IERC721 public immutable names;

    mapping(uint256 tokenId => Listing) private _listings;

    event Listed(uint256 indexed tokenId, address indexed seller, uint256 price);
    event SaleCancelled(uint256 indexed tokenId, address indexed seller);
    event Sold(uint256 indexed tokenId, address indexed seller, address indexed buyer, uint256 price);

    error ZeroAddress();
    error ZeroPrice();
    error NotTokenOwner(uint256 tokenId, address caller);
    error NotSeller(uint256 tokenId, address caller);
    error NotActive(uint256 tokenId);
    error SelfPurchase(uint256 tokenId);

    constructor(IERC20 token_, IERC721 names_) {
        if (address(token_) == address(0) || address(names_) == address(0)) revert ZeroAddress();
        token = token_;
        names = names_;
    }

    /// @notice Escrow a handle and list it at `price` (token atomic units).
    function list(uint256 tokenId, uint256 price) external nonReentrant {
        if (price == 0) revert ZeroPrice();
        if (names.ownerOf(tokenId) != msg.sender) revert NotTokenOwner(tokenId, msg.sender);
        if (_listings[tokenId].active) revert NotActive(tokenId);

        _listings[tokenId] = Listing({seller: msg.sender, price: price, active: true});
        emit Listed(tokenId, msg.sender, price);
        names.transferFrom(msg.sender, address(this), tokenId);
    }

    /// @notice Buy a listed handle: price to the seller, NFT to the buyer, atomically.
    function buy(uint256 tokenId) external nonReentrant {
        Listing storage listing = _listings[tokenId];
        if (!listing.active) revert NotActive(tokenId);
        if (msg.sender == listing.seller) revert SelfPurchase(tokenId);

        address seller = listing.seller;
        uint256 price = listing.price;
        delete _listings[tokenId];

        emit Sold(tokenId, seller, msg.sender, price);
        token.safeTransferFrom(msg.sender, seller, price);
        names.transferFrom(address(this), msg.sender, tokenId);
    }

    /// @notice Cancel a listing and take the handle back.
    function cancel(uint256 tokenId) external nonReentrant {
        Listing storage listing = _listings[tokenId];
        if (!listing.active) revert NotActive(tokenId);
        if (msg.sender != listing.seller) revert NotSeller(tokenId, msg.sender);

        address seller = listing.seller;
        delete _listings[tokenId];

        emit SaleCancelled(tokenId, seller);
        names.transferFrom(address(this), seller, tokenId);
    }

    function listingOf(uint256 tokenId) external view returns (address seller, uint256 price, bool active) {
        Listing storage listing = _listings[tokenId];
        return (listing.seller, listing.price, listing.active);
    }
}
