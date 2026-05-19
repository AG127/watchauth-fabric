package com.watchauth.model;

public class VerificationEvent {

    private String timestamp;
    private String result;
    private String deviceContext;
    private String approxLocation;
    private String txId;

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
