@isTest
public class GenerateAgencyRenewalControleerTest {
	 @IsTest
    static void testGenerateAgencyRenewalDoc() {
        Account agency = new Account(Name = 'Test Agency');
        insert agency;

        GenerateAgencyRenewalControleer.Requests request = new GenerateAgencyRenewalControleer.Requests();
        request.AgencyRecordId = agency.Id;
        List<GenerateAgencyRenewalControleer.Requests> requestList = new List<GenerateAgencyRenewalControleer.Requests>{ request };

        Test.startTest();
        GenerateAgencyRenewalControleer.generateAgencyRenewalDoc(requestList);
        Test.stopTest();

    }
}