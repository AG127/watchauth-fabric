package com.watchauth.chaincode;

import com.owlike.genson.annotation.JsonProperty;
import org.hyperledger.fabric.contract.annotation.DataType;
import org.hyperledger.fabric.contract.annotation.Property;

/**
 * Stored on-asset verification attempts (capped list) for audits.
 */
@DataType(namespace = "watchauth")
public class VerificationEvent {

    @Property()
    private String timestamp;
    @Property()
    private String result;
    @Property()
    private String deviceContext;
    @Property()
    private String approxLocation;
    @Property()
    private String txId;

    public VerificationEvent() {
    }

    public VerificationEvent(
            @JsonProperty("timestamp") String timestamp,
            @JsonProperty("result") String result,
            @JsonProperty("deviceContext") String deviceContext,
            @JsonProperty("approxLocation") String approxLocation,
            @JsonProperty("txId") String txId) {
        this.timestamp = timestamp;
        this.result = result;
        this.deviceContext = deviceContext;
        this.approxLocation = approxLocation;
        this.txId = txId;
    }

    public String getTimestamp() {
        return timestamp;
    }

    public void setTimestamp(String timestamp) {
        this.timestamp = timestamp;
    }

    public String getResult() {
        return result;
    }

    public void setResult(String result) {
        this.result = result;
    }

    public String getDeviceContext() {
        return deviceContext;
    }

    public void setDeviceContext(String deviceContext) {
        this.deviceContext = deviceContext;
    }

    public String getApproxLocation() {
        return approxLocation;
    }

    public void setApproxLocation(String approxLocation) {
        this.approxLocation = approxLocation;
    }

    public String getTxId() {
        return txId;
    }

    public void setTxId(String txId) {
        this.txId = txId;
    }
}
