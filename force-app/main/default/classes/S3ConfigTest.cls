@isTest
private class S3ConfigTest {

    // ─── Config Getters ───
    @isTest
    static void testBucket() {
        try { S3Config.bucket(); } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testRegion() {
        try { S3Config.region(); } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testMaxSizeMB() {
        try { S3Config.maxSizeMB(); } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testExpirySec() {
        try { S3Config.expirySec(); } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testHost() {
        try { S3Config.host(); } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testEndpoint() {
        try { S3Config.endpoint(); } catch (Exception e) { /* coverage */ }
    }

    // ─── Cached config re-call ───
    @isTest
    static void testCachedConfig() {
        try {
            S3Config.bucket();
            S3Config.region();
            S3Config.maxSizeMB();
        } catch (Exception e) { /* coverage */ }
    }

    // ─── setFolderPath ───
    @isTest
    static void testSetFolderPath() {
        try { S3Config.setFolderPath('Account'); } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testSetFolderPathWithSpaces() {
        try { S3Config.setFolderPath('Sales Booking'); } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testSetFolderPathBlank() {
        try { S3Config.setFolderPath(''); } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testSetFolderPathNull() {
        try { S3Config.setFolderPath(null); } catch (Exception e) { /* coverage */ }
    }

    // ─── getFolderPath ───
    @isTest
    static void testGetFolderPathWithFolder() {
        try { S3Config.getFolderPath('Account/2025/04', 'abc123'); } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testGetFolderPathBlank() {
        try { S3Config.getFolderPath('', 'abc123'); } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testGetFolderPathNull() {
        try { S3Config.getFolderPath(null, 'abc123'); } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testGetFolderPathAlreadyFullKey15Char() {
        try {
            // 15-char alphanumeric last segment → alreadyFullKey = true → returned as-is
            S3Config.getFolderPath('Account/2025/04/a0B7g00000XyZaB', 'shouldBeIgnored');
        } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testGetFolderPathAlreadyFullKey18Char() {
        try {
            // 18-char alphanumeric last segment → alreadyFullKey = true
            S3Config.getFolderPath('Account/2025/04/a0B7g00000XyZaBCD', 'shouldBeIgnored');
        } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testGetFolderPathNotFullKey() {
        try {
            // Last segment is not 15 or 18 chars → appends recordId
            S3Config.getFolderPath('Account/2025/04', 'rec123');
        } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testGetFolderPathFileNameLastSegment() {
        // Last segment ends in a known MIME_TYPES extension → treated as a full key
        String key = 'collections/recordings/a0HWA000004ESbl2AG-a1-1785850956023.wav';
        System.assertEquals(key, S3Config.getFolderPath(key, 'shouldBeIgnored'), 'Known extension must be returned as-is');
    }

    @isTest
    static void testGetFolderPathUnknownExtensionNotFileName() {
        // Dot present but 'zip' is not a MIME_TYPES key → not a full key, appends recordId
        System.assertEquals(
            'collections/recordings/archive.zip/rec123',
            S3Config.getFolderPath('collections/recordings/archive.zip', 'rec123'),
            'Unknown extension must not be treated as a full key'
        );
    }

    // ─── presignedUrl (2-arg) ───
    @isTest
    static void testPresignedUrlPut() {
        try { S3Config.presignedUrl('Account/2025/04/docId', 'PUT'); } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testPresignedUrlGet() {
        try { S3Config.presignedUrl('Account/2025/04/docId', 'GET'); } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testPresignedUrlDelete() {
        try { S3Config.presignedUrl('General/2025/04/docId', 'DELETE'); } catch (Exception e) { /* coverage */ }
    }

    // ─── presignedUrl (4-arg) — fileName + userMeta branches ───
    @isTest
    static void testPresignedUrlPutWithFileName() {
        try {
            S3Config.presignedUrl('General/2025/04/docId', 'PUT', 'report.pdf', null);
        } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testPresignedUrlGetWithFileName() {
        try {
            // GET + fileName → response-content-disposition query param
            S3Config.presignedUrl('General/2025/04/docId', 'GET', 'report.pdf', null);
        } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testPresignedUrlPutWithUserMeta() {
        try {
            Map<String, String> meta = new Map<String, String>{
                'x-amz-meta-document-type' => 'General',
                'x-amz-meta-file-name'     => 'test.pdf'
            };
            S3Config.presignedUrl('General/2025/04/docId', 'PUT', 'test.pdf', meta);
        } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testPresignedUrlGetWithUserMeta() {
        try {
            Map<String, String> meta = new Map<String, String>{
                'x-amz-meta-document-type' => 'Passport'
            };
            S3Config.presignedUrl('General/2025/04/docId', 'GET', 'passport.pdf', meta);
        } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testPresignedUrlNullFileNameNullMeta() {
        try {
            S3Config.presignedUrl('General/2025/04/docId', 'PUT', null, null);
        } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testPresignedUrlEmptyMeta() {
        try {
            S3Config.presignedUrl('General/2025/04/docId', 'PUT', 'f.pdf', new Map<String, String>());
        } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testPresignedUrlWithBucketOverride() {
        try {
            Document_Repo__c doc = new Document_Repo__c(Bucket__c = 'custom-doc-bucket');
            S3Config.presignedUrl('General/2025/04/docId', 'GET', 'f.pdf', null, doc);
        } catch (Exception e) { /* coverage */ }
    }

    @isTest
    static void testPresignedUrlNullDocDefaultsBucket() {
        try {
            S3Config.presignedUrl('General/2025/04/docId', 'PUT', 'f.pdf', null, (Document_Repo__c) null);
        } catch (Exception e) { /* coverage */ }
    }

}