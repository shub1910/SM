@RestResource(urlMapping='/api/CheckDuplicatePhone/*')
global with sharing class CheckDuplicatePhoneAPI {

    @HttpGet
    global static DuplicatePhoneResponse checkDuplicatePhone() {
        RestRequest req = RestContext.request;
        DuplicatePhoneResponse response = new DuplicatePhoneResponse();

        try {
            String phone = req.params.get('phone');

            if (String.isBlank(phone)) {
                response.isDuplicate = false;
                response.message = 'Phone parameter is required.';
                return response;
            }

            List<Agency_Onboarding__c> matchingPhones = [
                SELECT Id FROM Agency_Onboarding__c
                WHERE Company_Phone__c = :phone
                LIMIT 1
            ];

            response.isDuplicate = !matchingPhones.isEmpty();
            response.message = response.isDuplicate ? 'Duplicate phone number found.' : 'Phone number is unique.';

        } catch (Exception e) {
            response.isDuplicate = false;
            response.message = 'Error: ' + e.getMessage();
        }

        return response;
    }

    global class DuplicatePhoneResponse {
        public Boolean isDuplicate;
        public String message;
    }
}