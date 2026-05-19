package com.watchauth.chaincode;

import com.owlike.genson.annotation.JsonProperty;
import org.hyperledger.fabric.contract.annotation.DataType;
import org.hyperledger.fabric.contract.annotation.Property;

import java.util.ArrayList;
import java.util.List;

/**
 * Watch asset with provenance, supply-chain, NFC/QR, and verification metadata.
 */
@DataType(namespace = "watchauth")
public class Watch {

    @DataType(namespace = "watchauth")
    public enum Status {
        AUTHENTIC,
        STOLEN,
        FAKE,
        SUSPICIOUS,
        BLACKLISTED,
        RETIRED
    }

    @DataType(namespace = "watchauth")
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

    @DataType(namespace = "watchauth")
    public static class TransferEvent {
        @Property()
        private String timestamp;
        @Property()
        private String from;
        @Property()
        private String to;
        @Property()
        private String txId;

        public TransferEvent() {
        }

        public TransferEvent(
                @JsonProperty("timestamp") String timestamp,
                @JsonProperty("from") String from,
                @JsonProperty("to") String to,
                @JsonProperty("txId") String txId) {
            this.timestamp = timestamp;
            this.from = from;
            this.to = to;
            this.txId = txId;
        }

        public String getTimestamp() {
            return timestamp;
        }

        public void setTimestamp(String timestamp) {
            this.timestamp = timestamp;
        }

        public String getFrom() {
            return from;
        }

        public void setFrom(String from) {
            this.from = from;
        }

        public String getTo() {
            return to;
        }

        public void setTo(String to) {
            this.to = to;
        }

        public String getTxId() {
            return txId;
        }

        public void setTxId(String txId) {
            this.txId = txId;
        }
    }

    @Property()
    private String watchId;
    @Property()
    private String serialNo;
    @Property()
    private String model;
    @Property()
    private String nfcHash;
    @Property()
    private String nfcTagRef;
    @Property()
    private String qrRef;
    @Property()
    private String manufacturerId;
    @Property()
    private String currentOwner;
    @Property()
    private String pendingTransferTo;
    @Property()
    private Status status;
    @Property()
    private SupplyChainStatus supplyChainStatus;
    @Property()
    private List<TransferEvent> history;
    @Property()
    private String packagingState;
    @Property()
    private String storeDisplayState;
    @Property()
    private boolean warrantyActivated;
    @Property()
    private String description;
    @Property()
    private long packageSealedAt;
    @Property()
    private long packageOpenedAt;
    @Property()
    private String customerIdHash;
    @Property()
    private long saleTimestamp;
    @Property()
    private boolean deactivated;
    @Property()
    private String deactivateReason;
    @Property()
    private long lastNfcReadCounter;
    @Property()
    private List<VerificationEvent> verificationEvents;
    @Property()
    private String packagingBatchId;
    /** When pendingTransferTo is set: seller (current owner) must confirm. */
    @Property()
    private boolean sellerTransferConfirmed;
    /** When pendingTransferTo is set: receiver must confirm before ownership changes. */
    @Property()
    private boolean receiverTransferConfirmed;

    public Watch() {
        this.history = new ArrayList<>();
        this.verificationEvents = new ArrayList<>();
    }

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
        if (history == null) {
            history = new ArrayList<>();
        }
        return history;
    }

    public void setHistory(List<TransferEvent> history) {
        this.history = history != null ? history : new ArrayList<>();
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
        if (verificationEvents == null) {
            verificationEvents = new ArrayList<>();
        }
        return verificationEvents;
    }

    public void setVerificationEvents(List<VerificationEvent> verificationEvents) {
        this.verificationEvents = verificationEvents != null ? verificationEvents : new ArrayList<>();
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

    public void addHistoryEvent(TransferEvent event) {
        getHistory().add(event);
    }

    public void addVerificationEvent(VerificationEvent event) {
        List<VerificationEvent> list = getVerificationEvents();
        list.add(event);
        final int max = 50;
        while (list.size() > max) {
            list.remove(0);
        }
    }
}
