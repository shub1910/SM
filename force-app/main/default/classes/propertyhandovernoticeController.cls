public class propertyhandovernoticeController {
	
    public String todayDate {get;set;}
    public String firstName {get;set;}
    public String middleName {get;set;}
    public String lastName {get;set;}
    public String projectName {get;set;}
    public String serviceCharges {get;set;}
    public String customerUnitName {get;set;}
    public String handOverCharges {get;set;}
    
    public propertyhandovernoticeController() {
        todayDate = String.valueOf(System.today());
        Id recordId = ApexPages.currentPage().getParameters().get('id');

        // query Customer_Units
        List<Customer_Unit__c> cus = [SELECT Id, Name, 
                                      Account__r.FirstName, Account__r.MiddleName, Account__r.LastName,
                                      Project__c, Project__r.Name, Project__r.Service_Charges__c
                                      FROM Customer_Unit__c WHERE Id = :recordId];
        
        if(!cus.isEmpty()) {
            customerUnitName = ' & ' + cus[0].Name;
            
            Project__c pr = cus[0].Project__r;
            Account acc = cus[0].Account__r;
            
            if(pr != null) {
                projectName = pr.Name;   
                serviceCharges = String.valueOf(pr.Service_Charges__c);
                
                // query Other_Charges
                List<Other_Charges__c> ocs = [SELECT Id, Project__r.Name, Charges_Name__c, Price_Number__c
                                              FROM Other_Charges__c
                                              WHERE Project__c = :pr.Id
                                              AND Charges_Name__c = 'Handover Charges'];
                
                if(!ocs.isEmpty())
                    handOverCharges = String.valueOf(ocs[0].Price_Number__c);
            }
            
            if(acc != null) {
                firstName = acc.FirstName;
                middleName = acc.MiddleName;
                lastName = acc.LastName;
            }
        }
                
        /*todayDate = String.valueOf(System.today());
        Id recordId = ApexPages.currentPage().getParameters().get('id');

        List<Sales_Booking__c> sbs = [SELECT Id, Account__r.FirstName, Account__r.MiddleName, 
                                      Account__r.LastName,
                                      Project__c, Project__r.Name, Project__r.Service_Charges__c
                                      FROM Sales_Booking__c WHERE Id = :recordId];
        
        if(sbs[0].Project__r != null) {
         	projectName = sbs[0].Project__r.Name;   
        }
            
        if(sbs[0].Account__r != null) {
            firstName = sbs[0].Account__r.FirstName;
            middleName = sbs[0].Account__r.MiddleName;
            lastName = sbs[0].Account__r.LastName;
            serviceCharges = String.valueOf(sbs[0].Project__r.Service_Charges__c);   
        }
        
        List<Customer_Unit__c> cus = [SELECT Id, Name
                                      FROM Customer_Unit__c
                                      WHERE Sales_Booking__c = :sbs[0].Id ORDER BY CreatedDate DESC];
        
        if(!cus.isEmpty())
            customerUnitName = ' & ' + cus[0].Name;
        
        List<Other_Charges__c> ocs = [SELECT Id, Project__r.Name, Charges_Name__c, Price_Number__c
                                      FROM Other_Charges__c
                                      WHERE Project__c = :sbs[0].Project__c
                                      AND Charges_Name__c = 'Handover Charges'];
		
        if(!ocs.isEmpty())
            handOverCharges = String.valueOf(ocs[0].Price_Number__c);*/
    }
    
}