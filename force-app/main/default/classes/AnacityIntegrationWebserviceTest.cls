@IsTest
global class AnacityIntegrationWebserviceTest {

    private static void setupRequest(String method, String uri, String body) {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.httpMethod = method;
        req.requestURI = uri;
        if (body != null) req.requestBody = Blob.valueOf(body);
        RestContext.request = req;
        RestContext.response = res;
    }

    /**
     * NOTE:
     * - This test class assumes your main class has these @TestVisible flags:
     *     @TestVisible private static Boolean BYPASS_FOR_TESTS;
     *     @TestVisible private static Boolean FORCE_EXCEPTION;
     *
     * - Also assumes your main class is structured so that even when BYPASS_FOR_TESTS = true,
     *   it still executes common response + logging lines (so they can be covered).
     *   (i.e., it should not keep all logging inside "if(!BYPASS_FOR_TESTS)" blocks.)
     */

    // ================= POST: SUCCESS ROUTES =================

    @IsTest
    static void testPostRoutes_Success() {
        AnacityIntegrationWebservice.BYPASS_FOR_TESTS = true;
        AnacityIntegrationWebservice.FORCE_EXCEPTION = false;

        try {
            setupRequest('POST', '/samanaSFDC/createreceipts', '{"data":"test"}');
            AnacityIntegrationWebservice.handlePost();
            System.assertEquals(200, RestContext.response.statusCode);
            System.assertNotEquals(null, RestContext.response.responseBody);

            setupRequest('POST', '/samanaSFDC/docs/generatereceipt', '{"data":"test"}');
            AnacityIntegrationWebservice.handlePost();
            System.assertEquals(200, RestContext.response.statusCode);
            System.assertNotEquals(null, RestContext.response.responseBody);

            setupRequest('POST', '/samanaSFDC/docs/generatesoa', '{"data":"test"}');
            AnacityIntegrationWebservice.handlePost();
            System.assertEquals(200, RestContext.response.statusCode);
            System.assertNotEquals(null, RestContext.response.responseBody);

            setupRequest('POST', '/samanaSFDC/docs/previewsoa', '{"data":"test"}');
            AnacityIntegrationWebservice.handlePost();
            System.assertEquals(200, RestContext.response.statusCode);
            System.assertNotEquals(null, RestContext.response.responseBody);

        } finally {
            AnacityIntegrationWebservice.BYPASS_FOR_TESTS = false;
        }
    }

    // ================= GET: SUCCESS ROUTES =================

    @IsTest
    static void testGetRoutes_Success() {
        AnacityIntegrationWebservice.BYPASS_FOR_TESTS = true;
        AnacityIntegrationWebservice.FORCE_EXCEPTION = false;

        try {
            setupRequest('GET', '/samanaSFDC/newsalesbookings', null);
            AnacityIntegrationWebservice.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            System.assertNotEquals(null, RestContext.response.responseBody);

            setupRequest('GET', '/samanaSFDC/paymentsummary', null);
            AnacityIntegrationWebservice.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            System.assertNotEquals(null, RestContext.response.responseBody);

            setupRequest('GET', '/samanaSFDC/property/installments', null);
            AnacityIntegrationWebservice.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            System.assertNotEquals(null, RestContext.response.responseBody);

            setupRequest('GET', '/samanaSFDC/getreceipts', null);
            AnacityIntegrationWebservice.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            System.assertNotEquals(null, RestContext.response.responseBody);

        } finally {
            AnacityIntegrationWebservice.BYPASS_FOR_TESTS = false;
        }
    }

    // ================= INVALID ROUTES =================

    @IsTest
    static void testInvalidRoutes() {
        AnacityIntegrationWebservice.BYPASS_FOR_TESTS = true;
        AnacityIntegrationWebservice.FORCE_EXCEPTION = false;

        try {
            setupRequest('POST', '/samanaSFDC/invalidroute', '{"x":"y"}');
            AnacityIntegrationWebservice.handlePost();
            System.assertEquals(404, RestContext.response.statusCode);
            System.assertNotEquals(null, RestContext.response.responseBody);

            setupRequest('GET', '/samanaSFDC/invalidroute', null);
            AnacityIntegrationWebservice.handleGet();
            System.assertEquals(404, RestContext.response.statusCode);
            System.assertNotEquals(null, RestContext.response.responseBody);

        } finally {
            AnacityIntegrationWebservice.BYPASS_FOR_TESTS = false;
        }
    }

    // ================= CATCH: POST =================

    @IsTest
    static void testPostCatchBlock() {
        AnacityIntegrationWebservice.BYPASS_FOR_TESTS = true;

        try {
            setupRequest('POST', '/samanaSFDC/createreceipts', '{"data":"test"}');

            AnacityIntegrationWebservice.FORCE_EXCEPTION = true;
            AnacityIntegrationWebservice.handlePost();
            AnacityIntegrationWebservice.FORCE_EXCEPTION = false;

            System.assertEquals(400, RestContext.response.statusCode);
            System.assertNotEquals(null, RestContext.response.responseBody);

        } finally {
            AnacityIntegrationWebservice.FORCE_EXCEPTION = false;
            AnacityIntegrationWebservice.BYPASS_FOR_TESTS = false;
        }
    }

    // ================= CATCH: GET =================

    @IsTest
    static void testGetCatchBlock() {
        AnacityIntegrationWebservice.BYPASS_FOR_TESTS = true;

        try {
            setupRequest('GET', '/samanaSFDC/paymentsummary', null);

            AnacityIntegrationWebservice.FORCE_EXCEPTION = true;
            AnacityIntegrationWebservice.handleGet();
            AnacityIntegrationWebservice.FORCE_EXCEPTION = false;

            System.assertEquals(400, RestContext.response.statusCode);
            System.assertNotEquals(null, RestContext.response.responseBody);

        } finally {
            AnacityIntegrationWebservice.FORCE_EXCEPTION = false;
            AnacityIntegrationWebservice.BYPASS_FOR_TESTS = false;
        }
    }
}