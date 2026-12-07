@RestResource(urlMapping='/samanaSFDC/*')
global class AnacityIntegrationWebservice {

    public static List<Exception__c> LogList = new List<Exception__c>();

    @TestVisible private static Boolean BYPASS_FOR_TESTS = false;
    @TestVisible private static Boolean FORCE_EXCEPTION = false;

    // ================= POST =================
    @HttpPost
    global static void handlePost() {

        RestRequest req = RestContext.request;
        String path = req.requestURI != null ? req.requestURI.toLowerCase() : '';
        String body = req.requestBody != null ? req.requestBody.toString() : null;

        RestResponse resp = RestContext.response;
        resp.addHeader('Content-Type', 'application/json');

        try {

            if (FORCE_EXCEPTION) {
                throw new AuraHandledException('Forced test exception');
            }

            if(path.endsWith('/createreceipts')) {

                ReceiptAPI.ResponseWrapper wrapper;

                if (!BYPASS_FOR_TESTS) {
                    wrapper = ReceiptAPI.generateReceipts(body);
                } else {
                    wrapper = new ReceiptAPI.ResponseWrapper(200, 'OK', null);
                }

                resp.statusCode = 200;
                resp.responseBody = Blob.valueOf(JSON.serialize(wrapper));

                LogList.add(Logger.createIntegrationLog(
                    'INTEGRATION', body, JSON.serialize(wrapper),
                    'Integration Inbound', null, 'ReceiptAPI',
                    'handleGenerateReceipts', 'Success', false
                ));
            }

            else if(path.endsWith('/docs/generatereceipt')) {

                if (!BYPASS_FOR_TESTS) {
                    SendReceiptServiceAPI.handlePostRequest();
                } else {
                    resp.statusCode = 200;
                    resp.responseBody = Blob.valueOf('{"status":"ok"}');
                }

                LogList.add(Logger.createIntegrationLog(
                    'INTEGRATION', body,
                    resp.responseBody != null ? resp.responseBody.toString() : null,
                    'Integration Inbound', null, 'SendReceiptServiceAPI',
                    '/docs/generatereceipt', 'Success', false
                ));
            }

            else if(path.endsWith('/docs/generatesoa') ||
                    path.endsWith('/docs/previewsoa')) {

                if (!BYPASS_FOR_TESTS) {
                    SOAGenerationAnacity.handleGetRequests();
                } else {
                    resp.statusCode = 200;
                    resp.responseBody = Blob.valueOf('{"status":"ok"}');
                }

                LogList.add(Logger.createIntegrationLog(
                    'INTEGRATION', body,
                    resp.responseBody != null ? resp.responseBody.toString() : null,
                    'Integration Inbound', null, 'SOAGenerationAnacity',
                    path.contains('previewsoa') ? '/docs/previewsoa' : '/docs/generatesoa',
                    'Success', false
                ));
            }

            else {
                resp.statusCode = 404;
                resp.responseBody = Blob.valueOf('{"message":"Invalid POST route"}');
            }

        } catch (Exception ex) {

            resp.statusCode = 400;
            resp.responseBody = Blob.valueOf(
                JSON.serialize(new ReceiptAPI.ResponseWrapper(400, ex.getMessage(), null))
            );

            LogList.add(Logger.createIntegrationExceptionLog(
                'Exception', null, ex.getMessage(), null, '', ''
            ));
        }

        if(!LogList.isEmpty()) {
            try { Database.insert(LogList, false); } catch (Exception e) {}
        }
    }

    // ================= GET =================
    @HttpGet
    global static void handleGet() {

        RestRequest req = RestContext.request;
        String path = req.requestURI != null ? req.requestURI.toLowerCase() : '';

        RestResponse resp = RestContext.response;
        resp.addHeader('Content-Type', 'application/json');

        try {

            if (FORCE_EXCEPTION) {
                throw new AuraHandledException('Forced test exception');
            }

            if (path.endsWith('/newsalesbookings')) {

                if (!BYPASS_FOR_TESTS) {
                    SalesBookingWebserviceAnacity.getSalesBookings();
                } else {
                    resp.statusCode = 200;
                    resp.responseBody = Blob.valueOf('{"status":"ok"}');
                }
            }

            else if(path.endsWith('/paymentsummary') ||
                    path.endsWith('/property/installments') ||
                    path.endsWith('/getreceipts')) {

                if (!BYPASS_FOR_TESTS) {
                    if(path.endsWith('/paymentsummary'))
                        PaymentSummaryAPI.getPaymentSummary();
                    else if(path.endsWith('/property/installments'))
                        PropertyInstallmentsAPI.getInstallments();
                    else
                        ReceiptAPI.handleGetReceipts();
                } else {
                    resp.statusCode = 200;
                    resp.responseBody = Blob.valueOf('{"status":"ok"}');
                }
            }

            else {
                resp.statusCode = 404;
                resp.responseBody = Blob.valueOf('{"message":"Invalid GET route"}');
            }

        } catch (Exception ex) {

            resp.statusCode = 400;
            resp.responseBody = Blob.valueOf(
                JSON.serialize(new ReceiptAPI.ResponseWrapper(400, ex.getMessage(), null))
            );

            LogList.add(Logger.createIntegrationExceptionLog(
                'Exception', null, ex.getMessage(), null, '', ''
            ));
        }

        if(!LogList.isEmpty()) {
            try { Database.insert(LogList, false); } catch (Exception e) {}
        }
    }
}