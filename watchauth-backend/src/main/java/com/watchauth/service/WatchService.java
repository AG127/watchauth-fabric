package com.watchauth.service;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.watchauth.dto.NfcVerifyApiDtos;
import com.watchauth.dto.WatchApiDtos;
import com.watchauth.events.DomainLedgerEvent;
import com.watchauth.model.Watch;
import org.hyperledger.fabric.client.CommitException;
import org.hyperledger.fabric.client.CommitStatusException;
import org.hyperledger.fabric.client.Contract;
import org.hyperledger.fabric.client.EndorseException;
import org.hyperledger.fabric.client.GatewayException;
import org.hyperledger.fabric.client.SubmitException;
import org.springframework.context.annotation.Lazy;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.List;

/**
 * Fabric Gateway wrapper: writes use {@link Contract#submitTransaction} (waits for commit
 * confirmation per SDK defaults); reads use {@link Contract#evaluateTransaction}.
 */
@Service
public class WatchService {

    private final Contract contract;
    private final ObjectMapper objectMapper;
    private final ApplicationEventPublisher eventPublisher;

    public WatchService(@Lazy Contract contract, ObjectMapper objectMapper, ApplicationEventPublisher eventPublisher) {
        this.contract = contract;
        this.objectMapper = objectMapper;
        this.eventPublisher = eventPublisher;
    }

    public Watch mintWatch(String serialNo, String model, String nfcHash)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("mintWatch", serialNo, model, nfcHash);
        Watch w = deserializeWatch(response);
        emit("mintWatch", w.getWatchId());
        return w;
    }

    public Watch createWatchAsset(String serialNo, String model, String nfcHash, String nfcTagRef, String qrRef,
                                  String manufacturerId, String initialStatus, String packagingBatchId)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("createWatchAsset", serialNo, model, nfcHash,
                nullToEmpty(nfcTagRef), nullToEmpty(qrRef), nullToEmpty(manufacturerId),
                nullToEmpty(initialStatus), nullToEmpty(packagingBatchId));
        Watch w = deserializeWatch(response);
        emit("createWatchAsset", w.getWatchId());
        return w;
    }

    public boolean assetExists(String watchId) throws GatewayException {
        byte[] r = contract.evaluateTransaction("assetExists", watchId);
        return Boolean.parseBoolean(new String(r, StandardCharsets.UTF_8));
    }

    public Watch getWatch(String watchId) throws GatewayException, IOException {
        byte[] response = contract.evaluateTransaction("getWatch", watchId);
        return deserializeWatch(response);
    }

    public List<Watch> getAllWatches() throws GatewayException, IOException {
        byte[] response = contract.evaluateTransaction("getAllWatches");
        return objectMapper.readValue(new String(response, StandardCharsets.UTF_8), new TypeReference<List<Watch>>() {});
    }

    /**
     * Resolves {@code tagId} against on-ledger watches (watch id, NFC tag ref, or NFC hash).
     * Returns AUTHENTIC payload only when a matching asset exists and {@link Watch.Status} is AUTHENTIC.
     */
    public NfcVerifyApiDtos.NfcVerifyResponse verifyNfcTagRegistration(String tagId) throws GatewayException, IOException {
        if (tagId == null || tagId.isBlank()) {
            return NfcVerifyApiDtos.NfcVerifyResponse.fake();
        }
        String t = tagId.trim();
        List<Watch> all = getAllWatches();
        Watch found = null;
        for (Watch w : all) {
            if (t.equalsIgnoreCase(nullToEmpty(w.getWatchId()))) {
                found = w;
                break;
            }
            String ref = w.getNfcTagRef();
            if (ref != null && !ref.isBlank() && t.equalsIgnoreCase(ref.trim())) {
                found = w;
                break;
            }
            String hash = w.getNfcHash();
            if (hash != null && !hash.isBlank() && t.equalsIgnoreCase(hash.trim())) {
                found = w;
                break;
            }
        }
        if (found == null) {
            return NfcVerifyApiDtos.NfcVerifyResponse.fake();
        }
        if (found.getStatus() == null || found.getStatus() != Watch.Status.AUTHENTIC) {
            return NfcVerifyApiDtos.NfcVerifyResponse.fake();
        }
        return NfcVerifyApiDtos.NfcVerifyResponse.authentic(found);
    }

    public NfcVerifyApiDtos.NfcWriteResponse prepareNfcWrite(String watchId, String tagId, String payload)
            throws GatewayException, IOException, EndorseException, SubmitException, CommitStatusException, CommitException {
        if (watchId == null || watchId.isBlank()) {
            throw new IllegalArgumentException("watchId is required");
        }
        if (!assetExists(watchId.trim())) {
            throw new IllegalArgumentException("Watch not found");
        }
        final Watch watch = getWatch(watchId.trim());
        final String effectivePayload = (payload == null || payload.isBlank()) ? watch.getWatchId() : payload.trim();
        String effectiveTagId = nullToEmpty(tagId).trim();
        if (!effectiveTagId.isEmpty()) {
            registerNfcBinding(watch.getWatchId(), effectiveTagId, watch.getNfcHash());
        }
        return new NfcVerifyApiDtos.NfcWriteResponse(
                effectiveTagId.isEmpty() ? "READY" : "BOUND",
                watch.getWatchId(),
                effectivePayload,
                effectiveTagId.isEmpty() ? null : effectiveTagId,
                effectiveTagId.isEmpty()
                        ? "Write this payload to the NFC tag, then submit the discovered tag id."
                        : "NFC tag registered successfully."
        );
    }

    public List<WatchApiDtos.LedgerHistoryEntry> getWatchHistory(String watchId) throws GatewayException, IOException {
        byte[] response = contract.evaluateTransaction("getWatchHistory", watchId);
        String json = new String(response, StandardCharsets.UTF_8);
        return objectMapper.readValue(json, new TypeReference<List<WatchApiDtos.LedgerHistoryEntry>>() {});
    }

    public Watch updateWatchMetadata(String watchId, String packagingState, String storeDisplayState,
                                     String warrantyActivated, String description)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("updateWatchMetadata", watchId,
                nullToEmpty(packagingState), nullToEmpty(storeDisplayState),
                nullToEmpty(warrantyActivated), description == null ? "" : description);
        Watch w = deserializeWatch(response);
        emit("updateWatchMetadata", watchId);
        return w;
    }

    public Watch proposeDualOrgTransfer(String watchId, String newOwner, String actingAs)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("proposeDualOrgTransfer", watchId, newOwner, nullToEmpty(actingAs));
        Watch w = deserializeWatch(response);
        emit("proposeDualOrgTransfer", watchId);
        return w;
    }

    public Watch confirmTransferSeller(String watchId, String actingAs)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("confirmTransferSeller", watchId, nullToEmpty(actingAs));
        Watch w = deserializeWatch(response);
        emit("confirmTransferSeller", watchId);
        return w;
    }

    public Watch confirmTransferReceiver(String watchId, String actingAs)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("confirmTransferReceiver", watchId, nullToEmpty(actingAs));
        Watch w = deserializeWatch(response);
        emit("confirmTransferReceiver", watchId);
        return w;
    }

    public com.watchauth.dto.WatchApiDtos.DualOrgTransferStatusResponse getDualOrgTransferStatus(String watchId)
            throws GatewayException, IOException {
        // Chaincode returns a small JSON map. Be defensive about field names across versions.
        byte[] r = contract.evaluateTransaction("getDualOrgTransferStatus", watchId);
        String raw = new String(r, StandardCharsets.UTF_8);
        JsonNode n = objectMapper.readTree(raw);

        String pending = text(n, "pendingTransferTo");
        String currentOwner = text(n, "currentOwner");
        String supplyChainStatus = text(n, "supplyChainStatus");

        // Primary keys (current)
        Boolean sellerConfirmed = bool(n, "sellerConfirmed");
        Boolean receiverConfirmed = bool(n, "receiverConfirmed");
        // Back-compat keys (older payloads)
        if (sellerConfirmed == null) sellerConfirmed = bool(n, "sellerTransferConfirmed");
        if (receiverConfirmed == null) receiverConfirmed = bool(n, "receiverTransferConfirmed");

        return new com.watchauth.dto.WatchApiDtos.DualOrgTransferStatusResponse(
                pending,
                sellerConfirmed != null && sellerConfirmed,
                receiverConfirmed != null && receiverConfirmed,
                currentOwner,
                supplyChainStatus
        );
    }

    private static String text(JsonNode n, String key) {
        if (n == null || !n.has(key) || n.get(key).isNull()) return "";
        String v = n.get(key).asText("");
        return v == null ? "" : v;
    }

    private static Boolean bool(JsonNode n, String key) {
        if (n == null || !n.has(key) || n.get(key).isNull()) return null;
        JsonNode v = n.get(key);
        if (v.isBoolean()) return v.booleanValue();
        if (v.isNumber()) return v.intValue() != 0;
        if (v.isTextual()) {
            String s = v.asText("").trim().toLowerCase();
            if (s.isEmpty()) return null;
            if (s.equals("true") || s.equals("1") || s.equals("yes")) return true;
            if (s.equals("false") || s.equals("0") || s.equals("no")) return false;
        }
        return null;
    }

    public Watch transferWatch(String watchId, String newOwner, String actingAs)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("transferWatch", watchId, newOwner, nullToEmpty(actingAs));
        Watch w = deserializeWatch(response);
        emit("transferWatch", watchId);
        return w;
    }

    public Watch rejectDelivery(String watchId, String reason, String actingAs)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("rejectDelivery", watchId, reason == null ? "" : reason,
                nullToEmpty(actingAs));
        Watch w = deserializeWatch(response);
        emit("rejectDelivery", watchId);
        return w;
    }

    public Watch markSoldToCustomer(String watchId, String customerIdHash, String saleTimestampIso, String actingAs)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("markSoldToCustomer", watchId, customerIdHash,
                saleTimestampIso == null ? "" : saleTimestampIso, nullToEmpty(actingAs));
        Watch w = deserializeWatch(response);
        emit("markSoldToCustomer", watchId);
        return w;
    }

    public WatchApiDtos.ValidateTransferResponse validateTransferRequest(String watchId, String actingAs)
            throws GatewayException, IOException {
        byte[] r = contract.evaluateTransaction("validateTransferRequest", watchId, nullToEmpty(actingAs));
        return objectMapper.readValue(new String(r, StandardCharsets.UTF_8), WatchApiDtos.ValidateTransferResponse.class);
    }

    public Watch updateSupplyChainStatus(String watchId, String statusName)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("updateSupplyChainStatus", watchId, statusName);
        Watch w = deserializeWatch(response);
        emit("updateSupplyChainStatus", watchId);
        return w;
    }

    public Watch markPackageSealed(String watchId)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("markPackageSealed", watchId);
        Watch w = deserializeWatch(response);
        emit("markPackageSealed", watchId);
        return w;
    }

    public Watch markPackageOpened(String watchId)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("markPackageOpened", watchId);
        Watch w = deserializeWatch(response);
        emit("markPackageOpened", watchId);
        return w;
    }

    public Watch flagAssetAsSuspicious(String watchId, String note)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("flagAssetAsSuspicious", watchId, note == null ? "" : note);
        Watch w = deserializeWatch(response);
        emit("flagAssetAsSuspicious", watchId);
        return w;
    }

    public Watch deactivateAsset(String watchId, String reason)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("deactivateAsset", watchId, reason == null ? "" : reason);
        Watch w = deserializeWatch(response);
        emit("deactivateAsset", watchId);
        return w;
    }

    public Watch registerNfcBinding(String watchId, String nfcTagRef, String nfcHash)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("registerNfcBinding", watchId, nfcTagRef, nfcHash);
        Watch w = deserializeWatch(response);
        emit("registerNfcBinding", watchId);
        return w;
    }

    public boolean verifyNfcScan(String watchId, String nfcResponseHash)
            throws EndorseException, SubmitException, CommitStatusException, CommitException {
        byte[] response = contract.submitTransaction("verifyNfcScan", watchId, nfcResponseHash);
        return Boolean.parseBoolean(new String(response, StandardCharsets.UTF_8));
    }

    public boolean verifyNfcTap(String watchId, String nfcResponseHash, long readCounter,
                              String deviceContext, String approxLocation)
            throws EndorseException, SubmitException, CommitStatusException, CommitException {
        byte[] response = contract.submitTransaction("verifyNfcTap", watchId, nfcResponseHash,
                String.valueOf(readCounter),
                deviceContext == null ? "" : deviceContext,
                approxLocation == null ? "" : approxLocation);
        return Boolean.parseBoolean(new String(response, StandardCharsets.UTF_8));
    }

    public boolean validateSunMessage(String watchId, String sunMessageHex) throws GatewayException {
        byte[] r = contract.evaluateTransaction("validateSunMessage", watchId, sunMessageHex);
        return Boolean.parseBoolean(new String(r, StandardCharsets.UTF_8));
    }

    public WatchApiDtos.ReplayCounterResponse checkReplayCounter(String watchId, long proposedCounter)
            throws GatewayException, IOException {
        byte[] r = contract.evaluateTransaction("checkReplayCounter", watchId, String.valueOf(proposedCounter));
        return objectMapper.readValue(new String(r, StandardCharsets.UTF_8), WatchApiDtos.ReplayCounterResponse.class);
    }

    public Watch recordVerificationEvent(String watchId, String result, String deviceContext, String approxLocation)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("recordVerificationEvent", watchId,
                result == null ? "" : result,
                deviceContext == null ? "" : deviceContext,
                approxLocation == null ? "" : approxLocation);
        Watch w = deserializeWatch(response);
        emit("recordVerificationEvent", watchId);
        return w;
    }

    public String generateBoxQr(String watchId)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("generateBoxQr", watchId);
        String raw = new String(response, StandardCharsets.UTF_8).trim();
        String code;
        if (raw.startsWith("\"")) {
            code = objectMapper.readValue(raw, String.class);
        } else {
            code = raw;
        }
        emit("generateBoxQr", watchId);
        return code;
    }

    public WatchApiDtos.QrVerifyResponse verifyBoxQr(String qrCode, String expectedStage)
            throws GatewayException, IOException {
        byte[] r = contract.evaluateTransaction("verifyBoxQr", qrCode, expectedStage == null ? "" : expectedStage);
        return objectMapper.readValue(new String(r, StandardCharsets.UTF_8), WatchApiDtos.QrVerifyResponse.class);
    }

    public Watch bindQrToAsset(String watchId, String qrCode, String packagingBatchId)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("bindQrToAsset", watchId, qrCode,
                packagingBatchId == null ? "" : packagingBatchId);
        Watch w = deserializeWatch(response);
        emit("bindQrToAsset", watchId);
        return w;
    }

    public Watch reissuePackagingCode(String watchId, String oldQrCode, String newPackagingBatchId)
            throws EndorseException, SubmitException, CommitStatusException, CommitException, IOException {
        byte[] response = contract.submitTransaction("reissuePackagingCode", watchId,
                oldQrCode == null ? "" : oldQrCode,
                newPackagingBatchId == null ? "" : newPackagingBatchId);
        Watch w = deserializeWatch(response);
        emit("reissuePackagingCode", watchId);
        return w;
    }

    public String getInvokerIdentity() throws GatewayException {
        byte[] r = contract.evaluateTransaction("getInvokerIdentity");
        return new String(r, StandardCharsets.UTF_8);
    }

    public String getInvokerMspId() throws GatewayException {
        byte[] r = contract.evaluateTransaction("getInvokerMspId");
        return new String(r, StandardCharsets.UTF_8);
    }

    public boolean assertRole(String roleName) throws GatewayException {
        byte[] r = contract.evaluateTransaction("assertRole", roleName);
        return Boolean.parseBoolean(new String(r, StandardCharsets.UTF_8));
    }

    public boolean canCreateAsset() throws GatewayException {
        byte[] r = contract.evaluateTransaction("canCreateAsset");
        return Boolean.parseBoolean(new String(r, StandardCharsets.UTF_8));
    }

    public WatchApiDtos.CanTransferResponse canTransferAsset(String watchId, String actingAs)
            throws GatewayException, IOException {
        byte[] r = contract.evaluateTransaction("canTransferAsset", watchId, nullToEmpty(actingAs));
        return objectMapper.readValue(new String(r, StandardCharsets.UTF_8), WatchApiDtos.CanTransferResponse.class);
    }

    private void emit(String operation, String watchId) {
        eventPublisher.publishEvent(new DomainLedgerEvent(operation, watchId, Instant.now()));
    }

    private Watch deserializeWatch(byte[] data) throws IOException {
        return objectMapper.readValue(new String(data, StandardCharsets.UTF_8), Watch.class);
    }

    private static String nullToEmpty(String s) {
        return s == null ? "" : s;
    }
}
