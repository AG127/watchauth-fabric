package com.watchauth.chaincode;

import com.owlike.genson.Genson;
import org.hyperledger.fabric.contract.Context;
import org.hyperledger.fabric.contract.ContractInterface;
import org.hyperledger.fabric.contract.annotation.Contract;
import org.hyperledger.fabric.contract.annotation.Default;
import org.hyperledger.fabric.contract.annotation.Info;
import org.hyperledger.fabric.contract.annotation.License;
import org.hyperledger.fabric.contract.annotation.Transaction;
import org.hyperledger.fabric.shim.ChaincodeException;
import org.hyperledger.fabric.shim.ChaincodeStub;
import org.hyperledger.fabric.shim.ledger.KeyModification;
import org.hyperledger.fabric.shim.ledger.KeyValue;
import org.hyperledger.fabric.shim.ledger.QueryResultsIterator;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Contract(
        name = "WatchContract",
        info = @Info(
                title = "Watch Authentication Contract",
                description = "Luxury watch provenance, supply chain, NFC/QR, and verification",
                version = "2.0.0",
                license = @License(
                        name = "Apache-2.0",
                        url = "http://www.apache.org/licenses/LICENSE-2.0.html"
                )
        )
)
@Default
public final class WatchContract implements ContractInterface {

    private static final String QR_PREFIX = "QR:";
    private static final String ROLE_MANUFACTURER = "MANUFACTURER";
    private static final String ROLE_DISTRIBUTOR = "DISTRIBUTOR";
    private static final String ROLE_RETAILER = "RETAILER";
    private static final String ROLE_ADMIN = "ADMIN";
    private static final String ROLE_AUDITOR = "AUDITOR";

    private enum WatchErrors {
        WATCH_NOT_FOUND,
        WATCH_ALREADY_EXISTS,
        UNAUTHORIZED_CLIENT,
        INVALID_ARGUMENT,
        INVALID_STATE,
        DUPLICATE_SERIAL,
        REPLAY_DETECTED
    }

    private static final Genson genson = new Genson();

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public void initLedger(final Context ctx) {
        // no-op
    }

    /** Legacy mint — manufacturer org only; owner on ledger is logical id MFR-DEFAULT. */
    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch mintWatch(final Context ctx, final String serialNo, final String model, final String nfcHash) {
        return createWatchAsset(ctx, serialNo, model, nfcHash, "", "", "", "AUTHENTIC", "");
    }

    /**
     * Manufacturer creates root provenance record.
     * Restricted to Org1MSP (demo manufacturer org).
     */
    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch createWatchAsset(
            final Context ctx,
            final String serialNo,
            final String model,
            final String nfcHash,
            final String nfcTagRef,
            final String qrRef,
            final String manufacturerId,
            final String initialStatus,
            final String packagingBatchId) {

        assertManufacturer(ctx);

        if (isNullOrEmpty(serialNo) || isNullOrEmpty(model) || isNullOrEmpty(nfcHash)) {
            throw new ChaincodeException("serialNo, model, and nfcHash are required",
                    WatchErrors.INVALID_ARGUMENT.toString());
        }

        final ChaincodeStub stub = ctx.getStub();
        if (serialExists(ctx, serialNo)) {
            throw new ChaincodeException("Serial already registered: " + serialNo,
                    WatchErrors.DUPLICATE_SERIAL.toString());
        }

        final String watchId = UUID.randomUUID().toString();
        if (watchExists(ctx, watchId)) {
            throw new ChaincodeException("Generated id collision", WatchErrors.WATCH_ALREADY_EXISTS.toString());
        }

        // Logical party id (same string Flutter uses as actingAs). Not the Fabric cert DN.
        final String mfr = isNullOrEmpty(manufacturerId) ? "MFR-DEFAULT" : manufacturerId.trim();
        final Watch.Status st = parseStatus(initialStatus, Watch.Status.AUTHENTIC);
        final String txId = stub.getTxId();
        final String timestamp = getTxTimestampIso(stub);

        Watch.TransferEvent event = new Watch.TransferEvent(timestamp, "", mfr, txId);
        List<Watch.TransferEvent> history = new ArrayList<>();
        history.add(event);

        Watch watch = new Watch();
        watch.setWatchId(watchId);
        watch.setSerialNo(serialNo);
        watch.setModel(model);
        watch.setNfcHash(nfcHash);
        watch.setNfcTagRef(nullToEmpty(nfcTagRef));
        watch.setQrRef(nullToEmpty(qrRef));
        watch.setManufacturerId(mfr);
        watch.setCurrentOwner(mfr);
        watch.setPendingTransferTo("");
        watch.setStatus(st);
        watch.setSupplyChainStatus(Watch.SupplyChainStatus.MANUFACTURED);
        watch.setHistory(history);
        watch.setPackagingState("");
        watch.setStoreDisplayState("");
        watch.setWarrantyActivated(false);
        watch.setDescription("");
        watch.setPackageSealedAt(0L);
        watch.setPackageOpenedAt(0L);
        watch.setCustomerIdHash("");
        watch.setSaleTimestamp(0L);
        watch.setDeactivated(false);
        watch.setDeactivateReason("");
        watch.setLastNfcReadCounter(-1L);
        watch.setVerificationEvents(new ArrayList<>());
        watch.setPackagingBatchId(nullToEmpty(packagingBatchId));

        putWatch(stub, watch);
        indexSerial(stub, serialNo, watchId);
        if (!isNullOrEmpty(qrRef)) {
            indexQr(stub, qrRef, watchId);
        }

        return watch;
    }

    @Transaction(intent = Transaction.TYPE.EVALUATE)
    public boolean assetExists(final Context ctx, final String watchId) {
        return watchExists(ctx, watchId);
    }

    @Transaction(intent = Transaction.TYPE.EVALUATE)
    public Watch getWatch(final Context ctx, final String watchId) {
        requireNonEmpty(watchId, "watchId");
        return getWatchInternal(ctx, watchId);
    }

    @Transaction(intent = Transaction.TYPE.EVALUATE)
    public Watch[] getAllWatches(final Context ctx) {
        ChaincodeStub stub = ctx.getStub();
        List<Watch> result = new ArrayList<>();
        QueryResultsIterator<KeyValue> iter = stub.getStateByRange("", "");
        try {
            for (KeyValue kv : iter) {
                String key = kv.getKey();
                if (key.startsWith("SERIAL:") || key.startsWith(QR_PREFIX)) {
                    continue;
                }
                String json = kv.getStringValue();
                if (json == null || json.isEmpty()) {
                    continue;
                }
                try {
                    Watch w = migrateWatch(genson.deserialize(json, Watch.class));
                    if (w.getWatchId() != null) {
                        result.add(w);
                    }
                } catch (Exception ignored) {
                    // skip non-watch keys
                }
            }
        } finally {
            closeIter(iter);
        }
        return result.toArray(new Watch[0]);
    }

    /** Fabric key history for audit (blockchain timeline). */
    @Transaction(intent = Transaction.TYPE.EVALUATE)
    public String getWatchHistory(final Context ctx, final String watchId) {
        requireNonEmpty(watchId, "watchId");
        getWatchInternal(ctx, watchId);
        ChaincodeStub stub = ctx.getStub();
        List<Map<String, Object>> entries = new ArrayList<>();
        QueryResultsIterator<KeyModification> hi = stub.getHistoryForKey(watchId);
        try {
            for (KeyModification km : hi) {
                Map<String, Object> row = new LinkedHashMap<>();
                row.put("txId", km.getTxId());
                row.put("timestamp", formatHistoryInstant(km.getTimestamp()));
                row.put("isDelete", km.isDeleted());
                byte[] val = km.getValue();
                row.put("value", val == null ? "" : new String(val, StandardCharsets.UTF_8));
                entries.add(row);
            }
        } finally {
            closeIter(hi);
        }
        return genson.serialize(entries);
    }

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch updateWatchMetadata(
            final Context ctx,
            final String watchId,
            final String packagingState,
            final String storeDisplayState,
            final String warrantyActivated,
            final String description) {
        Watch w = getWatchInternal(ctx, watchId);
        assertNotDeactivated(w);
        if (!isNullOrEmpty(packagingState)) {
            w.setPackagingState(packagingState);
        }
        if (!isNullOrEmpty(storeDisplayState)) {
            w.setStoreDisplayState(storeDisplayState);
        }
        if (!isNullOrEmpty(warrantyActivated)) {
            w.setWarrantyActivated("true".equalsIgnoreCase(warrantyActivated) || "1".equals(warrantyActivated));
        }
        if (description != null) {
            w.setDescription(description);
        }
        putWatch(ctx.getStub(), w);
        return w;
    }

    /**
     * Seller (current logical owner) proposes transfer to {@code newOwner}.
     * Ownership does not change until both {@link #confirmTransferSeller} and {@link #confirmTransferReceiver} run.
     */
    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch proposeDualOrgTransfer(final Context ctx, final String watchId, final String newOwner,
                                        final String actingAs) {
        requireNonEmpty(watchId, "watchId");
        requireNonEmpty(newOwner, "newOwner");
        requireNonEmpty(actingAs, "actingAs");
        Watch w = getWatchInternal(ctx, watchId);
        assertNotDeactivated(w);
        if (!actingAs.equals(w.getCurrentOwner())) {
            throw new ChaincodeException("actingAs must match current owner on ledger",
                    WatchErrors.UNAUTHORIZED_CLIENT.toString());
        }
        if (!isNullOrEmpty(w.getPendingTransferTo())) {
            throw new ChaincodeException("Transfer already pending", WatchErrors.INVALID_STATE.toString());
        }
        w.setPendingTransferTo(newOwner);
        w.setSellerTransferConfirmed(false);
        w.setReceiverTransferConfirmed(false);
        w.setSupplyChainStatus(Watch.SupplyChainStatus.DELIVERY_PENDING);
        putWatch(ctx.getStub(), w);
        return w;
    }

    /** Previous org (seller) accepts the handoff. */
    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch confirmTransferSeller(final Context ctx, final String watchId, final String actingAs) {
        requireNonEmpty(actingAs);
        ChaincodeStub stub = ctx.getStub();
        Watch w = getWatchInternal(ctx, watchId);
        assertNotDeactivated(w);
        if (isNullOrEmpty(w.getPendingTransferTo())) {
            throw new ChaincodeException("No pending dual-org transfer", WatchErrors.INVALID_STATE.toString());
        }
        if (!actingAs.equals(w.getCurrentOwner())) {
            throw new ChaincodeException("Only current owner (seller org) can confirm",
                    WatchErrors.UNAUTHORIZED_CLIENT.toString());
        }
        w.setSellerTransferConfirmed(true);
        w = finalizeDualOrgTransferIfReady(stub, w);
        putWatch(stub, w);
        return w;
    }

    /** New org (receiver) accepts delivery; when seller already confirmed, ownership updates. */
    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch confirmTransferReceiver(final Context ctx, final String watchId, final String actingAs) {
        requireNonEmpty(actingAs);
        ChaincodeStub stub = ctx.getStub();
        Watch w = getWatchInternal(ctx, watchId);
        assertNotDeactivated(w);
        if (isNullOrEmpty(w.getPendingTransferTo())) {
            throw new ChaincodeException("No pending dual-org transfer", WatchErrors.INVALID_STATE.toString());
        }
        if (!actingAs.equals(w.getPendingTransferTo())) {
            throw new ChaincodeException("actingAs must match pending recipient",
                    WatchErrors.UNAUTHORIZED_CLIENT.toString());
        }
        w.setReceiverTransferConfirmed(true);
        w = finalizeDualOrgTransferIfReady(stub, w);
        putWatch(stub, w);
        return w;
    }

    /** Immediate transfer (single transaction, no dual-org approval). */
    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch transferWatch(final Context ctx, final String watchId, final String newOwner, final String actingAs) {
        requireNonEmpty(watchId);
        requireNonEmpty(newOwner);
        requireNonEmpty(actingAs);
        ChaincodeStub stub = ctx.getStub();
        Watch w = getWatchInternal(ctx, watchId);
        assertNotDeactivated(w);
        if (!actingAs.equals(w.getCurrentOwner())) {
            throw new ChaincodeException("actingAs must match current owner on ledger",
                    WatchErrors.UNAUTHORIZED_CLIENT.toString());
        }
        final String txId = stub.getTxId();
        final String ts = getTxTimestampIso(stub);
        w.addHistoryEvent(new Watch.TransferEvent(ts, w.getCurrentOwner(), newOwner, txId));
        w.setCurrentOwner(newOwner);
        clearPendingTransfer(w);
        putWatch(stub, w);
        return w;
    }

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch rejectDelivery(final Context ctx, final String watchId, final String reason, final String actingAs) {
        requireNonEmpty(actingAs);
        Watch w = getWatchInternal(ctx, watchId);
        assertNotDeactivated(w);
        final String pending = w.getPendingTransferTo();
        if (isNullOrEmpty(pending)) {
            throw new ChaincodeException("No pending delivery", WatchErrors.INVALID_STATE.toString());
        }
        if (!actingAs.equals(pending) && !actingAs.equals(w.getCurrentOwner())) {
            throw new ChaincodeException("Not authorized to reject", WatchErrors.UNAUTHORIZED_CLIENT.toString());
        }
        clearPendingTransfer(w);
        w.setSupplyChainStatus(Watch.SupplyChainStatus.DELIVERY_REJECTED);
        if (!isNullOrEmpty(reason)) {
            w.setDescription((w.getDescription() == null ? "" : w.getDescription()) + " [reject:" + reason + "]");
        }
        putWatch(ctx.getStub(), w);
        return w;
    }

    @Transaction(intent = Transaction.TYPE.EVALUATE)
    public String getDualOrgTransferStatus(final Context ctx, final String watchId) {
        Watch w = getWatchInternal(ctx, watchId);
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("pendingTransferTo", nullToEmpty(w.getPendingTransferTo()));
        m.put("sellerConfirmed", w.isSellerTransferConfirmed());
        m.put("receiverConfirmed", w.isReceiverTransferConfirmed());
        m.put("currentOwner", nullToEmpty(w.getCurrentOwner()));
        m.put("supplyChainStatus", w.getSupplyChainStatus() != null ? w.getSupplyChainStatus().name() : "");
        return genson.serialize(m);
    }

    private Watch finalizeDualOrgTransferIfReady(final ChaincodeStub stub, Watch w) {
        if (!w.isSellerTransferConfirmed() || !w.isReceiverTransferConfirmed()) {
            return w;
        }
        final String from = w.getCurrentOwner();
        final String to = w.getPendingTransferTo();
        if (isNullOrEmpty(to)) {
            throw new ChaincodeException("Pending recipient missing", WatchErrors.INVALID_STATE.toString());
        }
        final String txId = stub.getTxId();
        final String ts = getTxTimestampIso(stub);
        w.addHistoryEvent(new Watch.TransferEvent(ts, from, to, txId));
        w.setCurrentOwner(to);
        clearPendingTransfer(w);
        w.setSupplyChainStatus(Watch.SupplyChainStatus.IN_TRANSIT);
        return w;
    }

    private static void clearPendingTransfer(Watch w) {
        w.setPendingTransferTo("");
        w.setSellerTransferConfirmed(false);
        w.setReceiverTransferConfirmed(false);
    }

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch markSoldToCustomer(final Context ctx, final String watchId, final String customerIdHash,
                                    final String saleTimestampIso, final String actingAs) {
        requireNonEmpty(actingAs);
        Watch w = getWatchInternal(ctx, watchId);
        assertNotDeactivated(w);
        if (!actingAs.equals(w.getCurrentOwner())) {
            throw new ChaincodeException("actingAs must match current owner (retailer)",
                    WatchErrors.UNAUTHORIZED_CLIENT.toString());
        }
        if (w.getSupplyChainStatus() == Watch.SupplyChainStatus.SOLD || !isNullOrEmpty(w.getCustomerIdHash())) {
            throw new ChaincodeException("Watch is already sold",
                    WatchErrors.INVALID_STATE.toString());
        }
        if (!isNullOrEmpty(w.getPendingTransferTo())) {
            throw new ChaincodeException("Cannot sell while delivery/transfer is pending",
                    WatchErrors.INVALID_STATE.toString());
        }
        requireNonEmpty(customerIdHash, "customerIdHash");
        final String from = nullToEmpty(w.getCurrentOwner());
        w.setCustomerIdHash(customerIdHash);
        w.setSaleTimestamp(parseIsoToMillis(saleTimestampIso));
        w.setSupplyChainStatus(Watch.SupplyChainStatus.SOLD);
        // After sale, ownership is the end-customer (we don't store PII; customerIdHash is separate).
        w.setCurrentOwner("CUSTOMER");
        w.addHistoryEvent(new Watch.TransferEvent(getTxTimestampIso(ctx.getStub()), from, "CUSTOMER", ctx.getStub().getTxId()));
        putWatch(ctx.getStub(), w);
        return w;
    }

    @Transaction(intent = Transaction.TYPE.EVALUATE)
    public String validateTransferRequest(final Context ctx, final String watchId, final String actingAs) {
        Map<String, Object> out = new LinkedHashMap<>();
        try {
            Watch w = getWatchInternal(ctx, watchId);
            final String actor = nullToEmpty(actingAs);
            boolean ownerOk = !actor.isEmpty() && actor.equals(w.getCurrentOwner());
            boolean pendingOk = !isNullOrEmpty(w.getPendingTransferTo()) && actor.equals(w.getPendingTransferTo());
            boolean transferable = !w.isDeactivated()
                    && w.getStatus() != Watch.Status.BLACKLISTED
                    && w.getStatus() != Watch.Status.RETIRED;
            out.put("authorized", ownerOk || pendingOk);
            out.put("currentOwnerMatches", ownerOk);
            out.put("pendingRecipientMatches", pendingOk);
            out.put("transferableState", transferable);
            out.put("ok", transferable && (ownerOk || pendingOk));
            out.put("pendingTransferTo", nullToEmpty(w.getPendingTransferTo()));
            out.put("sellerConfirmed", w.isSellerTransferConfirmed());
            out.put("receiverConfirmed", w.isReceiverTransferConfirmed());
            boolean dualPending = !isNullOrEmpty(w.getPendingTransferTo());
            out.put("dualOrgPending", dualPending);
            out.put("needsSellerConfirm", dualPending && !w.isSellerTransferConfirmed());
            out.put("needsReceiverConfirm", dualPending && !w.isReceiverTransferConfirmed());
        } catch (ChaincodeException e) {
            out.put("ok", false);
            out.put("error", e.getMessage());
        }
        return genson.serialize(out);
    }

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch updateSupplyChainStatus(final Context ctx, final String watchId, final String statusName) {
        Watch w = getWatchInternal(ctx, watchId);
        assertNotDeactivated(w);
        w.setSupplyChainStatus(parseSupplyStatus(statusName));
        putWatch(ctx.getStub(), w);
        return w;
    }

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch markPackageSealed(final Context ctx, final String watchId) {
        Watch w = getWatchInternal(ctx, watchId);
        assertNotDeactivated(w);
        w.setPackageSealedAt(Instant.now().toEpochMilli());
        putWatch(ctx.getStub(), w);
        return w;
    }

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch markPackageOpened(final Context ctx, final String watchId) {
        Watch w = getWatchInternal(ctx, watchId);
        assertNotDeactivated(w);
        w.setPackageOpenedAt(Instant.now().toEpochMilli());
        putWatch(ctx.getStub(), w);
        return w;
    }

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch flagAssetAsSuspicious(final Context ctx, final String watchId, final String note) {
        Watch w = getWatchInternal(ctx, watchId);
        w.setStatus(Watch.Status.SUSPICIOUS);
        if (!isNullOrEmpty(note)) {
            w.setDescription((w.getDescription() == null ? "" : w.getDescription()) + " [flag:" + note + "]");
        }
        putWatch(ctx.getStub(), w);
        return w;
    }

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch deactivateAsset(final Context ctx, final String watchId, final String reason) {
        Watch w = getWatchInternal(ctx, watchId);
        w.setDeactivated(true);
        w.setDeactivateReason(nullToEmpty(reason));
        w.setStatus(Watch.Status.RETIRED);
        putWatch(ctx.getStub(), w);
        return w;
    }

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch registerNfcBinding(final Context ctx, final String watchId, final String nfcTagRef, final String nfcHash) {
        Watch w = getWatchInternal(ctx, watchId);
        assertNotDeactivated(w);
        requireNonEmpty(nfcTagRef, "nfcTagRef");
        requireNonEmpty(nfcHash, "nfcHash");
        w.setNfcTagRef(nfcTagRef);
        w.setNfcHash(nfcHash);
        putWatch(ctx.getStub(), w);
        return w;
    }

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public boolean verifyNfcScan(final Context ctx, final String watchId, final String nfcResponseHash) {
        return verifyNfcTap(ctx, watchId, nfcResponseHash, "-1", "", "");
    }

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public boolean verifyNfcTap(
            final Context ctx,
            final String watchId,
            final String nfcResponseHash,
            final String readCounter,
            final String deviceContext,
            final String approxLocation) {
        ChaincodeStub stub = ctx.getStub();
        Watch watch = getWatchInternal(ctx, watchId);
        assertNotDeactivated(watch);

        long counter = -1L;
        try {
            counter = Long.parseLong(readCounter);
        } catch (NumberFormatException e) {
            counter = -1L;
        }

        if (counter >= 0 && watch.getLastNfcReadCounter() >= 0 && counter <= watch.getLastNfcReadCounter()) {
            throw new ChaincodeException("NFC replay detected", WatchErrors.REPLAY_DETECTED.toString());
        }

        boolean match = nfcResponseHash != null && nfcResponseHash.equals(watch.getNfcHash());
        if (counter >= 0) {
            watch.setLastNfcReadCounter(counter);
        }

        final String txId = stub.getTxId();
        final String ts = getTxTimestampIso(stub);
        watch.addVerificationEvent(new VerificationEvent(
                ts,
                match ? "PASS" : "FAIL",
                nullToEmpty(deviceContext),
                nullToEmpty(approxLocation),
                txId
        ));

        if (!match && watch.getStatus() == Watch.Status.AUTHENTIC) {
            watch.setStatus(Watch.Status.SUSPICIOUS);
        }

        putWatch(stub, watch);
        return match;
    }

    /**
     * NTAG 424 DNA SUN/SDM placeholder: validates non-empty hex payload of minimum length.
     * Production should verify MAC/session keys off-chain or via HSM.
     */
    @Transaction(intent = Transaction.TYPE.EVALUATE)
    public boolean validateSunMessage(final Context ctx, final String watchId, final String sunMessageHex) {
        getWatchInternal(ctx, watchId);
        if (isNullOrEmpty(sunMessageHex)) {
            return false;
        }
        String hex = sunMessageHex.trim();
        if ((hex.length() & 1) != 0) {
            return false;
        }
        if (hex.length() < 16) {
            return false;
        }
        return hex.matches("[0-9a-fA-F]+");
    }

    @Transaction(intent = Transaction.TYPE.EVALUATE)
    public String checkReplayCounter(final Context ctx, final String watchId, final String proposedCounter) {
        Watch w = getWatchInternal(ctx, watchId);
        long pc;
        try {
            pc = Long.parseLong(proposedCounter);
        } catch (NumberFormatException e) {
            throw new ChaincodeException("Invalid counter", WatchErrors.INVALID_ARGUMENT.toString());
        }
        long last = w.getLastNfcReadCounter();
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("ok", last < 0 || pc > last);
        m.put("lastAccepted", last);
        m.put("proposed", pc);
        return genson.serialize(m);
    }

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch recordVerificationEvent(
            final Context ctx,
            final String watchId,
            final String result,
            final String deviceContext,
            final String approxLocation) {
        Watch w = getWatchInternal(ctx, watchId);
        final String txId = ctx.getStub().getTxId();
        final String ts = getTxTimestampIso(ctx.getStub());
        w.addVerificationEvent(new VerificationEvent(ts, nullToEmpty(result), nullToEmpty(deviceContext),
                nullToEmpty(approxLocation), txId));
        putWatch(ctx.getStub(), w);
        return w;
    }

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public String generateBoxQr(final Context ctx, final String watchId) {
        Watch w = getWatchInternal(ctx, watchId);
        assertNotDeactivated(w);
        String code = "BOX-" + UUID.randomUUID().toString().replace("-", "");
        if (!isNullOrEmpty(w.getQrRef())) {
            clearQrIndex(ctx.getStub(), w.getQrRef());
        }
        w.setQrRef(code);
        indexQr(ctx.getStub(), code, watchId);
        putWatch(ctx.getStub(), w);
        return code;
    }

    @Transaction(intent = Transaction.TYPE.EVALUATE)
    public String verifyBoxQr(final Context ctx, final String qrCode, final String expectedStage) {
        ChaincodeStub stub = ctx.getStub();
        String wid = stub.getStringState(QR_PREFIX + qrCode);
        Map<String, Object> res = new LinkedHashMap<>();
        if (isNullOrEmpty(wid)) {
            res.put("valid", false);
            res.put("reason", "unknown_qr");
            return genson.serialize(res);
        }
        Watch w = getWatchInternal(ctx, wid);
        boolean stageOk = isNullOrEmpty(expectedStage)
                || w.getSupplyChainStatus().name().equals(expectedStage);
        res.put("valid", stageOk);
        res.put("watchId", wid);
        res.put("supplyChainStatus", w.getSupplyChainStatus().name());
        if (!stageOk) {
            res.put("reason", "stage_mismatch");
        }
        return genson.serialize(res);
    }

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch bindQrToAsset(final Context ctx, final String watchId, final String qrCode, final String packagingBatchId) {
        requireNonEmpty(qrCode, "qrCode");
        Watch w = getWatchInternal(ctx, watchId);
        assertNotDeactivated(w);
        if (!isNullOrEmpty(w.getQrRef())) {
            clearQrIndex(ctx.getStub(), w.getQrRef());
        }
        String other = ctx.getStub().getStringState(QR_PREFIX + qrCode);
        if (!isNullOrEmpty(other) && !other.equals(watchId)) {
            throw new ChaincodeException("QR already bound", WatchErrors.INVALID_ARGUMENT.toString());
        }
        w.setQrRef(qrCode);
        w.setPackagingBatchId(nullToEmpty(packagingBatchId));
        indexQr(ctx.getStub(), qrCode, watchId);
        putWatch(ctx.getStub(), w);
        return w;
    }

    @Transaction(intent = Transaction.TYPE.SUBMIT)
    public Watch reissuePackagingCode(final Context ctx, final String watchId, final String oldQrCode,
                                      final String newPackagingBatchId) {
        Watch w = getWatchInternal(ctx, watchId);
        assertNotDeactivated(w);
        if (!isNullOrEmpty(oldQrCode) && oldQrCode.equals(w.getQrRef())) {
            clearQrIndex(ctx.getStub(), oldQrCode);
        }
        String code = "BOX-" + UUID.randomUUID().toString().replace("-", "");
        w.setQrRef(code);
        w.setPackagingBatchId(nullToEmpty(newPackagingBatchId));
        indexQr(ctx.getStub(), code, watchId);
        putWatch(ctx.getStub(), w);
        return w;
    }

    @Transaction(intent = Transaction.TYPE.EVALUATE)
    public String getInvokerIdentity(final Context ctx) {
        return ctx.getClientIdentity().getId();
    }

    @Transaction(intent = Transaction.TYPE.EVALUATE)
    public String getInvokerMspId(final Context ctx) {
        return ctx.getClientIdentity().getMSPID();
    }

    @Transaction(intent = Transaction.TYPE.EVALUATE)
    public boolean assertRole(final Context ctx, final String roleName) {
        String msp = ctx.getClientIdentity().getMSPID();
        switch (nullToEmpty(roleName).toUpperCase()) {
            case ROLE_MANUFACTURER:
                return "Org1MSP".equals(msp);
            case ROLE_DISTRIBUTOR:
            case ROLE_RETAILER:
                return "Org1MSP".equals(msp) || "Org2MSP".equals(msp);
            case ROLE_ADMIN:
            case ROLE_AUDITOR:
                return "Org1MSP".equals(msp) || "Org2MSP".equals(msp);
            default:
                return false;
        }
    }

    @Transaction(intent = Transaction.TYPE.EVALUATE)
    public boolean canCreateAsset(final Context ctx) {
        return "Org1MSP".equals(ctx.getClientIdentity().getMSPID());
    }

    @Transaction(intent = Transaction.TYPE.EVALUATE)
    public String canTransferAsset(final Context ctx, final String watchId, final String actingAs) {
        Map<String, Object> m = new LinkedHashMap<>();
        try {
            Watch w = getWatchInternal(ctx, watchId);
            String actor = nullToEmpty(actingAs);
            boolean noPending = isNullOrEmpty(w.getPendingTransferTo());
            m.put("canProposeDualOrgTransfer", !actor.isEmpty() && actor.equals(w.getCurrentOwner())
                    && noPending && !w.isDeactivated());
            m.put("canConfirmSeller", !actor.isEmpty() && actor.equals(w.getCurrentOwner())
                    && !noPending && !w.isSellerTransferConfirmed());
            m.put("canConfirmReceiver", !actor.isEmpty() && actor.equals(w.getPendingTransferTo())
                    && !w.isReceiverTransferConfirmed());
            m.put("canInitiate", !actor.isEmpty() && actor.equals(w.getCurrentOwner()) && !w.isDeactivated());
            m.put("canAcceptDelivery", !actor.isEmpty() && actor.equals(w.getPendingTransferTo()));
        } catch (Exception e) {
            m.put("canProposeDualOrgTransfer", false);
            m.put("canConfirmSeller", false);
            m.put("canConfirmReceiver", false);
            m.put("canInitiate", false);
            m.put("canAcceptDelivery", false);
        }
        return genson.serialize(m);
    }

    private static void assertManufacturer(Context ctx) {
        if (!"Org1MSP".equals(ctx.getClientIdentity().getMSPID())) {
            throw new ChaincodeException("Only manufacturer org (Org1MSP) can create assets",
                    WatchErrors.UNAUTHORIZED_CLIENT.toString());
        }
    }

    private static void assertNotDeactivated(Watch w) {
        if (w.isDeactivated()) {
            throw new ChaincodeException("Asset is deactivated", WatchErrors.INVALID_STATE.toString());
        }
    }

    private static Watch migrateWatch(Watch w) {
        if (w.getSupplyChainStatus() == null) {
            w.setSupplyChainStatus(Watch.SupplyChainStatus.MANUFACTURED);
        }
        if (w.getStatus() == null) {
            w.setStatus(Watch.Status.AUTHENTIC);
        }
        if (w.getVerificationEvents() == null) {
            w.setVerificationEvents(new ArrayList<>());
        }
        if (w.getPendingTransferTo() == null) {
            w.setPendingTransferTo("");
        }
        // Missing fields in older JSON: default false
        return w;
    }

    private Watch getWatchInternal(final Context ctx, final String watchId) {
        ChaincodeStub stub = ctx.getStub();
        String json = stub.getStringState(watchId);
        if (json == null || json.isEmpty()) {
            throw new ChaincodeException("Watch " + watchId + " does not exist",
                    WatchErrors.WATCH_NOT_FOUND.toString());
        }
        Watch w = genson.deserialize(json, Watch.class);
        return migrateWatch(w);
    }

    private static void putWatch(ChaincodeStub stub, Watch w) {
        stub.putStringState(w.getWatchId(), genson.serialize(migrateWatch(w)));
    }

    private boolean watchExists(final Context ctx, final String watchId) {
        ChaincodeStub stub = ctx.getStub();
        String json = stub.getStringState(watchId);
        return json != null && !json.isEmpty();
    }

    private boolean serialExists(final Context ctx, final String serialNo) {
        String key = "SERIAL:" + serialNo;
        String wid = ctx.getStub().getStringState(key);
        return wid != null && !wid.isEmpty();
    }

    private void indexSerial(ChaincodeStub stub, String serialNo, String watchId) {
        stub.putStringState("SERIAL:" + serialNo, watchId);
    }

    private void indexQr(ChaincodeStub stub, String qr, String watchId) {
        stub.putStringState(QR_PREFIX + qr, watchId);
    }

    private void clearQrIndex(ChaincodeStub stub, String qr) {
        if (!isNullOrEmpty(qr)) {
            stub.delState(QR_PREFIX + qr);
        }
    }

    private static String getTxTimestampIso(final ChaincodeStub stub) {
        Instant ts = stub.getTxTimestamp();
        return DateTimeFormatter.ISO_INSTANT.format(ts);
    }

    private static String formatHistoryInstant(Instant ts) {
        if (ts == null) {
            return "";
        }
        return DateTimeFormatter.ISO_INSTANT.format(ts);
    }

    private static long parseIsoToMillis(String iso) {
        if (isNullOrEmpty(iso)) {
            return Instant.now().toEpochMilli();
        }
        try {
            return Instant.parse(iso).toEpochMilli();
        } catch (Exception e) {
            return Instant.now().toEpochMilli();
        }
    }

    private static Watch.Status parseStatus(String s, Watch.Status def) {
        if (isNullOrEmpty(s)) {
            return def;
        }
        try {
            return Watch.Status.valueOf(s.trim().toUpperCase());
        } catch (Exception e) {
            return def;
        }
    }

    private static Watch.SupplyChainStatus parseSupplyStatus(String s) {
        return Watch.SupplyChainStatus.valueOf(s.trim().toUpperCase());
    }

    private static boolean isNullOrEmpty(String value) {
        return value == null || value.trim().isEmpty();
    }

    private static String nullToEmpty(String s) {
        return s == null ? "" : s;
    }

    private static void requireNonEmpty(String... args) {
        for (String a : args) {
            if (isNullOrEmpty(a)) {
                throw new ChaincodeException("Missing required argument", WatchErrors.INVALID_ARGUMENT.toString());
            }
        }
    }

    private static void closeIter(AutoCloseable iter) {
        if (iter != null) {
            try {
                iter.close();
            } catch (Exception ignored) {
            }
        }
    }
}
