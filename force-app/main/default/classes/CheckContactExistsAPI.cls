@RestResource(urlMapping='/api/CheckContactDetails')
global with sharing class CheckContactExistsAPI {

    @HttpGet
    global static void checkContactExists() {
        RestRequest req = RestContext.request;
        RestResponse resp = RestContext.response;
        Map<String, Object> res = new Map<String, Object>();

        try {
            String contactdetail = req.params.get('contactdetail');
            String type = req.params.get('type');

            if (String.isBlank(contactdetail) || String.isBlank(type)) {
                res.put('status', 'error');
                res.put('message', 'Both contactdetail and type are required.');
                resp.responseBody = Blob.valueOf(JSON.serialize(res));
                return;
            }

            contactdetail = contactdetail.trim();
            type = type.trim().toLowerCase();
            String empWhere = '';
            String onboardWhere = '';

            if (type == 'email') {

                empWhere =
                    'Email__c = :contactdetail OR ' +
                    'Email_Address__c = :contactdetail OR ' +
                    'Signatory_Email__c = :contactdetail';

                onboardWhere =
                    'Signatory_Email1__c = :contactdetail OR ' +
                    'Signatory_Email__c = :contactdetail OR ' +
                    'Company_Email__c = :contactdetail OR ' +
                    'Email__c = :contactdetail OR ' +
                    'Company_Alternate_Email_2__c = :contactdetail OR ' +
                    'Company_Alternate_Email_1__c = :contactdetail OR ' +
                    'Alternate_Email__c = :contactdetail';
            }
            else if (type == 'phone') {

                empWhere =
                    'Mobile_Number__c = :contactdetail OR ' +
                    'Signatory_Mobile__c = :contactdetail';

                onboardWhere =
                    'Signatory_Mobile__c = :contactdetail OR ' +
                    'Phone__c = :contactdetail OR ' +
                    'Company_Phone__c = :contactdetail';
            }
            else {
                res.put('status', 'error');
                res.put('message', 'Invalid type. Use "email" or "phone".');
                resp.responseBody = Blob.valueOf(JSON.serialize(res));
                return;
            }

            Boolean found = false;

            //Query Agency Employee
            List<Agency_Employee__c> empResults = Database.query(
                'SELECT Id FROM Agency_Employee__c WHERE ' + empWhere + ' LIMIT 1'
            );

            if (!empResults.isEmpty()) {
                found = true;
            } else {
                //Query Agency Onboarding
                List<Agency_Onboarding__c> onboardResults = Database.query(
                    'SELECT Id FROM Agency_Onboarding__c WHERE ' + onboardWhere + ' LIMIT 1'
                );
                found = !onboardResults.isEmpty();
            }

            res.put('status', found ? 'success' : 'error');

            if (type == 'email') {
                res.put('isEmailExists', found);
            }else {
                 res.put('isPhoneExists', found);
            }               

        } catch (Exception e) {
            res.put('status', 'error');
            res.put('message', 'Error: ' + e.getMessage());
        }

        resp.addHeader('Content-Type', 'application/json');
        resp.responseBody = Blob.valueOf(JSON.serialize(res));
    }
}