@RestResource(urlMapping='/api/CheckDuplicateEmail/*')
global with sharing class CheckDuplicateEmailAPI {

    @HttpGet
    global static DuplicateEmailResponse checkDuplicateEmail() {
        RestRequest req = RestContext.request;
        DuplicateEmailResponse response = new DuplicateEmailResponse();

        try {
            String email = req.params.get('email');

            if (String.isBlank(email)) {
                response.isDuplicate = false;
                response.message = 'Email parameter is required.';
                return response;
            }

            List<Agency_Onboarding__c> matchingEmails = [
                SELECT Id FROM Agency_Onboarding__c
                WHERE Email__c = :email
                LIMIT 1
            ];

            response.isDuplicate = !matchingEmails.isEmpty();
            response.message = response.isDuplicate ? 'Duplicate email found.' : 'Email is unique.';

        } catch (Exception e) {
            response.isDuplicate = false;
            response.message = 'Error: ' + e.getMessage();
        }

        return response;
    }

    global class DuplicateEmailResponse {
        public Boolean isDuplicate;
        public String message;
    }
}