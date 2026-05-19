package com.watchauth.gateway;

import org.hyperledger.fabric.client.Contract;
import org.hyperledger.fabric.client.Gateway;
import org.hyperledger.fabric.client.Hash;
import org.hyperledger.fabric.client.Network;
import org.hyperledger.fabric.client.identity.Identities;
import org.hyperledger.fabric.client.identity.Identity;
import org.hyperledger.fabric.client.identity.Signer;
import org.hyperledger.fabric.client.identity.Signers;
import org.hyperledger.fabric.client.identity.X509Identity;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Lazy;

import io.grpc.Grpc;
import io.grpc.ManagedChannel;
import io.grpc.TlsChannelCredentials;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.security.InvalidKeyException;
import java.security.cert.CertificateException;
import java.util.concurrent.TimeUnit;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

@Configuration
public class FabricGatewayConfig {

    private static final Logger log = LoggerFactory.getLogger(FabricGatewayConfig.class);

    @Value("${fabric.mspId:Org1MSP}")
    private String mspId;

    @Value("${fabric.channelName:mychannel}")
    private String channelName;

    @Value("${fabric.chaincodeName:watchauth}")
    private String chaincodeName;

    @Value("${fabric.cryptoPath:../test-network/organizations/peerOrganizations/org1.example.com}")
    private String cryptoPathStr;

    @Value("${fabric.peerEndpoint:localhost:7051}")
    private String peerEndpoint;

    @Value("${fabric.overrideAuthority:peer0.org1.example.com}")
    private String overrideAuthority;

    private Path getCryptoPath() {
        return Paths.get(cryptoPathStr).toAbsolutePath().normalize();
    }

    @Bean(destroyMethod = "shutdownNow")
    @Lazy
    public ManagedChannel grpcChannel() throws IOException {
        Path cryptoPath = getCryptoPath();
        Path tlsCertPath = cryptoPath.resolve(Path.of("peers/peer0.org1.example.com/tls/ca.crt"));
        if (!Files.isRegularFile(tlsCertPath)) {
            throw new IllegalStateException(
                    "Fabric TLS CA not found: " + tlsCertPath
                            + ". Expected test-network crypto. Set fabric.cryptoPath or run network from fabric-samples/test-network.");
        }
        var credentials = TlsChannelCredentials.newBuilder()
                .trustManager(tlsCertPath.toFile())
                .build();
        log.info("Fabric gRPC channel to {} (cryptoPath={})", peerEndpoint, cryptoPath);
        return Grpc.newChannelBuilder(peerEndpoint, credentials)
                .overrideAuthority(overrideAuthority)
                .build();
    }

    @Bean(destroyMethod = "close")
    @Lazy
    public Gateway gateway(ManagedChannel channel) throws IOException, CertificateException, InvalidKeyException {
        try {
            return Gateway.newInstance()
                    .identity(newIdentity())
                    .signer(newSigner())
                    .hash(Hash.SHA256)
                    .connection(channel)
                    // CCAAS-backed chaincode can take longer to spin up, so the Gateway call deadlines must
                    // exceed both peer-side launch time and commit/grpc round trips.
                    .evaluateOptions(options -> options.withDeadlineAfter(30, TimeUnit.SECONDS))
                    .endorseOptions(options -> options.withDeadlineAfter(45, TimeUnit.SECONDS))
                    .submitOptions(options -> options.withDeadlineAfter(45, TimeUnit.SECONDS))
                    .commitStatusOptions(options -> options.withDeadlineAfter(45, TimeUnit.SECONDS))
                    .connect();
        } catch (RuntimeException e) {
            String detail = deepestMessage(e);
            log.error("Fabric Gateway.connect() failed: {}", detail, e);
            throw new IllegalStateException(
                    "Fabric Gateway could not connect to peer at "
                            + peerEndpoint
                            + ". Start the test network (cd test-network && ./network.sh up), deploy chaincode, and ensure CCAAS "
                            + "containers are running if you use deploy-chaincode-ccaas.sh. Detail: "
                            + detail,
                    e);
        }
    }

    private static String deepestMessage(Throwable e) {
        Throwable cur = e;
        String last = null;
        while (cur != null) {
            if (cur.getMessage() != null && !cur.getMessage().isBlank()) {
                last = cur.getMessage();
            }
            cur = cur.getCause();
        }
        if (last != null) {
            return last;
        }
        StringBuilder sb = new StringBuilder();
        cur = e;
        while (cur != null) {
            if (sb.length() > 0) {
                sb.append(" <- ");
            }
            sb.append(cur.getClass().getSimpleName());
            cur = cur.getCause();
        }
        return sb.toString();
    }

    @Bean
    @Lazy
    public Network network(Gateway gateway) {
        return gateway.getNetwork(channelName);
    }

    @Bean
    @Lazy
    public Contract watchContract(Network network) {
        return network.getContract(chaincodeName);
    }

    private Identity newIdentity() throws IOException, CertificateException {
        Path cryptoPath = getCryptoPath();
        Path certDirPath = cryptoPath.resolve(Path.of("users/User1@org1.example.com/msp/signcerts"));
        try (var certReader = Files.list(certDirPath).findFirst()
                .map(path -> {
                    try {
                        return Files.newBufferedReader(path);
                    } catch (IOException e) {
                        throw new RuntimeException(e);
                    }
                }).orElseThrow()) {
            var certificate = Identities.readX509Certificate(certReader);
            return new X509Identity(mspId, certificate);
        }
    }

    private Signer newSigner() throws IOException, InvalidKeyException {
        Path cryptoPath = getCryptoPath();
        Path keyDirPath = cryptoPath.resolve(Path.of("users/User1@org1.example.com/msp/keystore"));
        try (var keyReader = Files.list(keyDirPath).findFirst()
                .map(path -> {
                    try {
                        return Files.newBufferedReader(path);
                    } catch (IOException e) {
                        throw new RuntimeException(e);
                    }
                }).orElseThrow()) {
            var privateKey = Identities.readPrivateKey(keyReader);
            return Signers.newPrivateKeySigner(privateKey);
        }
    }
}

