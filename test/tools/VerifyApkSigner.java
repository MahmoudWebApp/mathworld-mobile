import com.android.apksig.ApkVerifier;
import java.io.File;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.security.cert.X509Certificate;
import java.util.Arrays;
import java.util.HexFormat;

class VerifyApkSigner {
    static String sha1(byte[] bytes) throws Exception {
        return HexFormat.of().withUpperCase().formatHex(MessageDigest.getInstance("SHA-1").digest(bytes));
    }

    static void requireCertificate(X509Certificate cert, byte[] expected) throws Exception {
        if (cert == null || !Arrays.equals(cert.getEncoded(), expected)) {
            throw new SecurityException("APK contains a signer other than the registered certificate");
        }
    }

    public static void main(String[] args) throws Exception {
        if (args.length != 3) throw new IllegalArgumentException("APK, expected SHA-1, expected DER certificate required");
        byte[] expected = Files.readAllBytes(Path.of(args[2]));
        String fingerprint = args[1].replace(":", "").toUpperCase(java.util.Locale.ROOT);
        if (!fingerprint.matches("[0-9A-F]{40}") || !sha1(expected).equals(fingerprint)) {
            throw new SecurityException("Expected certificate does not match registered SHA-1");
        }
        ApkVerifier.Result result = new ApkVerifier.Builder(new File(args[0])).build().verify();
        if (!result.isVerified()) throw new SecurityException("APK signature verification failed: " + result.getErrors());
        var certificates = result.getSignerCertificates();
        System.out.println("Verified signer count: " + certificates.size());
        for (var cert : certificates) System.out.println("Verified certificate SHA-1: " + sha1(cert.getEncoded()));
        if (certificates.size() != 1) throw new SecurityException("Exactly one signer required");
        requireCertificate(certificates.get(0), expected);
        for (var signer : result.getV1SchemeSigners()) requireCertificate(signer.getCertificate(), expected);
        for (var signer : result.getV2SchemeSigners()) requireCertificate(signer.getCertificate(), expected);
        for (var signer : result.getV3SchemeSigners()) requireCertificate(signer.getCertificate(), expected);
        for (var signer : result.getV31SchemeSigners()) requireCertificate(signer.getCertificate(), expected);
        if (result.getSigningCertificateLineage() != null
                && result.getSigningCertificateLineage().getCertificatesInLineage().size() != 1) {
            throw new SecurityException("Unexpected certificate rotation");
        }
        System.out.println("Built APK signature verified against registered certificate.");
    }
}
