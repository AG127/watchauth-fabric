package com.watchauth.model;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

import java.util.ArrayList;
import java.util.List;

@JsonIgnoreProperties(ignoreUnknown = true)
public class Watch {

    public enum Status {
        AUTHENTIC,
        STOLEN,
        FAKE,
        SUSPICIOUS,
        BLACKLISTED,
        RETIRED
    }

    public enum SupplyChainStatus {
        MANUFACTURED,
        PACKED,
        SHIPPED,
        IN_TRANSIT,
        RECEIVED_AT_DISTRIBUTOR,
        RECEIVED_AT_RETAILER,
        SOLD,
        RESALE_PENDING,
        DELIVERY_PENDING,
        DELIVERY_REJECTED
    }

    private String watchId;

    @NotBlank
    private String serialNo;

    @NotBlank
    private String model;

    @NotBlank
    @Pattern(regexp = "^[A-Fa-f0-9]{64}$", message = "nfcHash must be a 64-character hex SHA-256 string")
    private String nfcHash;

    private String nfcTagRef;
    private String qrRef;
    private String manufacturerId;
    private String currentOwner;
    private String pendingTransferTo;
    private Status status;
    private SupplyChainStatus supplyChainStatus;
    private List<TransferEvent> history = new ArrayList<>();
    private String packagingState;
    private String storeDisplayState;
    private boolean warrantyActivated;
    private String description;
    private long packageSealedAt;
    private long packageOpenedAt;
    private String customerIdHash;
    private long saleTimestamp;
    private boolean deactivated;
    private String deactivateReason;
    private long lastNfcReadCounter;
    private List<VerificationEvent> verificationEvents = new ArrayList<>();
    private String packagingBatchId;
    private boolean sellerTransferConfirmed;
    private boolean receiverTransferConfirmed;

    public String getWatchId() {
        return watchId;
    }

    public void setWatchId(String watchId) {
        this.watchId = watchId;
    }

    public String getSerialNo() {
        return serialNo;
    }

    public void setSerialNo(String serialNo) {
        this.serialNo = serialNo;
    }

    public String getModel() {
        return model;
    }

    public void setModel(String model) {
        this.model = model;
    }

    public String getNfcHash() {
        return nfcHash;
    }

    public void setNfcHash(String nfcHash) {
        this.nfcHash = nfcHash;
    }

    public String getNfcTagRef() {
        return nfcTagRef;
    }

    public void setNfcTagRef(String nfcTagRef) {
        this.nfcTagRef = nfcTagRef;
    }

    public String getQrRef() {
        return qrRef;
    }

    public void setQrRef(String qrRef) {
        this.qrRef = qrRef;
    }

    public String getManufacturerId() {
        return manufacturerId;
    }

    public void setManufacturerId(String manufacturerId) {
        this.manufacturerId = manufacturerId;
    }

    public String getCurrentOwner() {
        return currentOwner;
    }

    public void setCurrentOwner(String currentOwner) {
        this.currentOwner = currentOwner;
    }

    public String getPendingTransferTo() {
        return pendingTransferTo;
    }

    public void setPendingTransferTo(String pendingTransferTo) {
        this.pendingTransferTo = pendingTransferTo;
    }

    public Status getStatus() {
        return status;
    }

    public void setStatus(Status status) {
        this.status = status;
    }

    public SupplyChainStatus getSupplyChainStatus() {
        return supplyChainStatus;
    }

    public void setSupplyChainStatus(SupplyChainStatus supplyChainStatus) {
        this.supplyChainStatus = supplyChainStatus;
    }

    public List<TransferEvent> getHistory() {
        return history;
    }

    public void setHistory(List<TransferEvent> history) {
        this.history = history;
    }

    public String getPackagingState() {
        return packagingState;
    }

    public void setPackagingState(String packagingState) {
        this.packagingState = packagingState;
    }

    public String getStoreDisplayState() {
        return storeDisplayState;
    }

    public void setStoreDisplayState(String storeDisplayState) {
        this.storeDisplayState = storeDisplayState;
    }

    public boolean isWarrantyActivated() {
        return warrantyActivated;
    }

    public void setWarrantyActivated(boolean warrantyActivated) {
        this.warrantyActivated = warrantyActivated;
    }

    public String getDescription() {
        return description;
    }

    public void setDescription(String description) {
        this.description = description;
    }

    public long getPackageSealedAt() {
        return packageSealedAt;
    }

    public void setPackageSealedAt(long packageSealedAt) {
        this.packageSealedAt = packageSealedAt;
    }

    public long getPackageOpenedAt() {
        return packageOpenedAt;
    }

    public void setPackageOpenedAt(long packageOpenedAt) {
        this.packageOpenedAt = packageOpenedAt;
    }

    public String getCustomerIdHash() {
        return customerIdHash;
    }

    public void setCustomerIdHash(String customerIdHash) {
        this.customerIdHash = customerIdHash;
    }

    public long getSaleTimestamp() {
        return saleTimestamp;
    }

    public void setSaleTimestamp(long saleTimestamp) {
        this.saleTimestamp = saleTimestamp;
    }

    public boolean isDeactivated() {
        return deactivated;
    }

    public void setDeactivated(boolean deactivated) {
        this.deactivated = deactivated;
    }

    public String getDeactivateReason() {
        return deactivateReason;
    }

    public void setDeactivateReason(String deactivateReason) {
        this.deactivateReason = deactivateReason;
    }

    public long getLastNfcReadCounter() {
        return lastNfcReadCounter;
    }

    public void setLastNfcReadCounter(long lastNfcReadCounter) {
        this.lastNfcReadCounter = lastNfcReadCounter;
    }

    public List<VerificationEvent> getVerificationEvents() {
        return verificationEvents;
    }

    public void setVerificationEvents(List<VerificationEvent> verificationEvents) {
        this.verificationEvents = verificationEvents;
    }

    public String getPackagingBatchId() {
        return packagingBatchId;
    }

    public void setPackagingBatchId(String packagingBatchId) {
        this.packagingBatchId = packagingBatchId;
    }

    public boolean isSellerTransferConfirmed() {
        return sellerTransferConfirmed;
    }

    public void setSellerTransferConfirmed(boolean sellerTransferConfirmed) {
        this.sellerTransferConfirmed = sellerTransferConfirmed;
    }

    public boolean isReceiverTransferConfirmed() {
        return receiverTransferConfirmed;
    }

    public void setReceiverTransferConfirmed(boolean receiverTransferConfirmed) {
        this.receiverTransferConfirmed = receiverTransferConfirmed;
    }
}
