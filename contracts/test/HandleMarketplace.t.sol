// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {AevumNames} from "../src/AevumNames.sol";
import {HandleMarketplace} from "../src/HandleMarketplace.sol";
import {MockUSD8} from "../src/mocks/MockUSD8.sol";

contract HandleMarketplaceTest is Test {
    AevumNames names;
    HandleMarketplace market;
    MockUSD8 token;

    address seller = makeAddr("seller");
    address buyer = makeAddr("buyer");

    uint256 adaId;
    uint256 bobId;

    function setUp() public {
        token = new MockUSD8();
        names = new AevumNames();
        market = new HandleMarketplace(IERC20(address(token)), names);

        vm.prank(seller);
        adaId = names.claim("ada");
        vm.prank(seller);
        bobId = names.claim("bob");

        token.mint(buyer, 1_000e6);
    }

    function _list(address who, uint256 tokenId, uint256 price) internal {
        vm.startPrank(who);
        names.approve(address(market), tokenId);
        market.list(tokenId, price);
        vm.stopPrank();
    }

    function test_listEscrowsAndRecordsPrice() public {
        _list(seller, adaId, 10e6);
        assertEq(names.ownerOf(adaId), address(market));
        (address listedSeller, uint256 price, bool active) = market.listingOf(adaId);
        assertEq(listedSeller, seller);
        assertEq(price, 10e6);
        assertTrue(active);
    }

    function test_buyPaysSellerAndMovesNft() public {
        _list(seller, adaId, 10e6);

        vm.startPrank(buyer);
        token.approve(address(market), 10e6);
        market.buy(adaId);
        vm.stopPrank();

        assertEq(names.ownerOf(adaId), buyer);
        assertEq(token.balanceOf(seller), 10e6);
        assertEq(token.balanceOf(buyer), 1_000e6 - 10e6);
        (, , bool active) = market.listingOf(adaId);
        assertFalse(active);
    }

    function test_cancelReturnsNft() public {
        _list(seller, bobId, 5e6);
        vm.prank(seller);
        market.cancel(bobId);
        assertEq(names.ownerOf(bobId), seller);
        (, , bool active) = market.listingOf(bobId);
        assertFalse(active);
    }

    function test_buyUnlistedReverts() public {
        vm.prank(buyer);
        vm.expectRevert(abi.encodeWithSelector(HandleMarketplace.NotActive.selector, adaId));
        market.buy(adaId);
    }

    function test_listByNonOwnerReverts() public {
        vm.prank(buyer);
        vm.expectRevert(abi.encodeWithSelector(HandleMarketplace.NotTokenOwner.selector, adaId, buyer));
        market.list(adaId, 10e6);
    }

    function test_selfBuyReverts() public {
        _list(seller, adaId, 10e6);
        vm.prank(seller);
        vm.expectRevert(abi.encodeWithSelector(HandleMarketplace.SelfPurchase.selector, adaId));
        market.buy(adaId);
    }

    function test_zeroPriceReverts() public {
        vm.prank(seller);
        vm.expectRevert(HandleMarketplace.ZeroPrice.selector);
        market.list(adaId, 0);
    }
}
