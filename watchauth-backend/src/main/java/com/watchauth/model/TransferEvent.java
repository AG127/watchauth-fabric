package com.watchauth.model;

public class TransferEvent {

    private String timestamp;
    private String from;
    private String to;
    private String txId;

    public TransferEvent() {
    }

    public TransferEvent(String timestamp, String from, String to, String txId) {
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

