// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

contract Swap24Market {
    struct Ad {
        uint256 id;
        address payable vendor;
        address tokenAddress;   // ERC20 token or address(0) for ETH
        string cryptoToken;     // e.g. "USDT" or "SEP-ETH"
        uint256 tokenAmount;    // locked amount (wei for ETH, token smallest unit for ERC20)
        uint256 priceInNaira;
        string paymentMethod;
        string rate;
        bool isActive;
        bool isETH;             // flag for ETH ads
    }

    uint256 private adCounter;
    mapping(uint256 => Ad) public ads;

    event AdCreated(
        uint256 indexed adId,
        address indexed vendor,
        address tokenAddress,
        string cryptoToken,
        uint256 tokenAmount,
        uint256 priceInNaira,
        string paymentMethod,
        string rate,
        bool isETH
    );

    event AdStatusChanged(uint256 indexed adId, bool isActive);
    event AdCancelled(uint256 indexed adId, address indexed vendor, uint256 amountReturned, bool isETH);

    // Allow contract to receive ETH (useful for refunds or tests)
    receive() external payable {}

    /**
     * @dev Create an ad (supports both ETH and ERC20)
     * For ETH ads: pass tokenAddress = address(0) and send ETH as msg.value equal to _tokenAmount
     * For ERC20 ads: pass tokenAddress = ERC20 contract address and ensure allowance has been set
     */
    function createAd(
        address _tokenAddress,
        string memory _cryptoToken,
        uint256 _tokenAmount,
        uint256 _priceInNaira,
        string memory _paymentMethod,
        string memory _rate
    ) public payable {
        require(_tokenAmount > 0, "Invalid amount");

        bool isETH = _tokenAddress == address(0);

        if (isETH) {
            // For ETH, msg.value must equal requested token amount (in wei)
            require(msg.value == _tokenAmount, "ETH amount mismatch");
        } else {
            // ERC20: check balance then transferFrom -> escrow
            IERC20 token = IERC20(_tokenAddress);
            require(token.balanceOf(msg.sender) >= _tokenAmount, "Insufficient token balance");
            _safeTransferFrom(_tokenAddress, msg.sender, address(this), _tokenAmount);
        }

        // Register ad
        adCounter++;
        ads[adCounter] = Ad({
            id: adCounter,
            vendor: payable(msg.sender),
            tokenAddress: _tokenAddress,
            cryptoToken: _cryptoToken,
            tokenAmount: _tokenAmount,
            priceInNaira: _priceInNaira,
            paymentMethod: _paymentMethod,
            rate: _rate,
            isActive: true,
            isETH: isETH
        });

        emit AdCreated(adCounter, msg.sender, _tokenAddress, _cryptoToken, _tokenAmount, _priceInNaira, _paymentMethod, _rate, isETH);
    }

    // Get a specific ad
    function getAd(uint256 _adId) public view returns (Ad memory) {
        require(_adId > 0 && _adId <= adCounter, "Ad does not exist");
        return ads[_adId];
    }

    // Get all ads
    function getAllAds() public view returns (Ad[] memory) {
        Ad[] memory allAds = new Ad[](adCounter);
        for (uint256 i = 1; i <= adCounter; i++) {
            allAds[i - 1] = ads[i];
        }
        return allAds;
    }

    // Pause or resume an ad
    function toggleAdStatus(uint256 _adId) public {
        Ad storage ad = ads[_adId];
        require(ad.vendor == msg.sender, "Not your ad");
        ad.isActive = !ad.isActive;
        emit AdStatusChanged(_adId, ad.isActive);
    }

    // Cancel an ad and refund vendor (escrow release)
    function cancelAd(uint256 _adId) public {
        Ad storage ad = ads[_adId];
        require(ad.vendor == msg.sender, "Not your ad");
        require(ad.isActive, "Ad already inactive");

        ad.isActive = false;

        if (ad.isETH) {
            // Refund ETH
            (bool sent, ) = ad.vendor.call{value: ad.tokenAmount}("");
            require(sent, "ETH refund failed");
        } else {
            // Refund ERC20 using safe transfer wrapper
            _safeTransfer(ad.tokenAddress, ad.vendor, ad.tokenAmount);
        }

        emit AdCancelled(_adId, ad.vendor, ad.tokenAmount, ad.isETH);
    }

    /* ---------------------------------------------------------------------
       Internal helpers: safe ERC20 interaction (handles tokens that do not
       return bool on transfer / transferFrom)
       --------------------------------------------------------------------- */

    function _safeTransferFrom(address token, address from, address to, uint256 value) internal {
        // bytes4(keccak256("transferFrom(address,address,uint256)")) == 0x23b872dd
        (bool success, bytes memory data) = token.call(abi.encodeWithSelector(0x23b872dd, from, to, value));
        require(success && (_isTrueOrEmpty(data)), "ERC20: transferFrom failed");
    }

    function _safeTransfer(address token, address to, uint256 value) internal {
        // bytes4(keccak256("transfer(address,uint256)")) == 0xa9059cbb
        (bool success, bytes memory data) = token.call(abi.encodeWithSelector(0xa9059cbb, to, value));
        require(success && (_isTrueOrEmpty(data)), "ERC20: transfer failed");
    }

    // returns true if data is empty OR decodes to true
    function _isTrueOrEmpty(bytes memory data) private pure returns (bool) {
        if (data.length == 0) {
            return true;
        }
        if (data.length == 32) {
            return abi.decode(data, (bool));
        }
        return false;
    }
}
