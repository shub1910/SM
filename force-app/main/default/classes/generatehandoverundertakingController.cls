public class generatehandoverundertakingController {
    
	public String todayDate {get;set;}
    public String firstName {get;set;}
    public String middleName {get;set;}
    public String lastName {get;set;}
    public String projectName {get;set;}
    public String grossArea {get;set;}
    public String businessUnit {get;set;}
    public String unitType {get;set;}
    public String serviceCharges {get;set;}
    public String passportNumber {get;set;}
    public String AddressLine1 {get;set;}
    public String customerUnitName {get;set;}
    public String handOverCharges {get;set;}
    public String SignatureEmail { get; set; }
    
    public List<PaymentPlanWrapper> ppWrap {get;set;}
    
    public generatehandoverundertakingController() {
        todayDate = String.valueOf(System.today());
        Id recordId = ApexPages.currentPage().getParameters().get('id');
        this.SignatureEmail = System.Label.SamanaSignatureEmail;
        // query Customer_Units
        List<Customer_Unit__c> cus = [SELECT Id, Name, 
                                      Inventory__r.Gross_Area__c,
                                      Account__r.FirstName, Account__r.MiddleName, Account__r.LastName,
                                      Account__r.Passport_Number__c, Account__r.Address_Line_1__c,
                                      Project__c, Project__r.Name, Project__r.Service_Charges__c, Project__r.Business_Unit__c,
                                      Project__r.Unit_Type__c, Unit_Type__c, Project__r.Operating_Unit__r.name
                                      FROM Customer_Unit__c WHERE Id = :recordId];
        
        
        if(!cus.isEmpty()) {
            customerUnitName = cus[0].Name;
            unitType = cus[0].Unit_Type__c;
            
            Inventory__c inv = cus[0].Inventory__r;
            Project__c pr = cus[0].Project__r;
            Account acc = cus[0].Account__r;
            
            if(inv != null) {
                grossArea = String.valueOf(inv.Gross_Area__c);
            }

            if(pr != null) {
                projectName = pr.Name;   
                serviceCharges = String.valueOf(pr.Service_Charges__c);
                businessUnit = pr.Operating_Unit__r.name;
                //unitType = pr.Unit_Type__c;
                
                // query Other_Charges
                List<Other_Charges__c> ocs = [SELECT Id, Project__r.Name, Charges_Name__c, Price_Number__c
                                              FROM Other_Charges__c
                                              WHERE Project__c = :pr.Id
                                              AND Charges_Name__c = 'Handover Charges'];
                
                if(!ocs.isEmpty())
                    handOverCharges = String.valueOf(ocs[0].Price_Number__c);
                
                ppWrap = new List<PaymentPlanWrapper> ();
                
                Integer index = 1;
                // iterate Selected_Payment_Plans
                for(Payment_Line_Item__c pli : [SELECT Id, Installment__c, Percent__c, Due_Amount_Number__c FROM Payment_Line_Item__c 
                                               WHERE Selected_Payment_Plan__r.Is_Active__c = true
                                               AND Selected_Payment_Plan__r.Customer_Unit__c = :cus[0].Id]) 
                {
                    ppWrap.add(new PaymentPlanWrapper(pli.Installment__c, String.valueOf(pli.Percent__c) + '%', String.valueOf(pli.Due_Amount_Number__c)));
                    index++;
                }
            }
            
            if(acc != null) {
                firstName = acc.FirstName;
                middleName = acc.MiddleName;
                lastName = acc.LastName;
                passportNumber = acc.Passport_Number__c;
                AddressLine1 = acc.Address_Line_1__c;
            }
        }
        
        /*List<Sales_Booking__c> sbs = [SELECT Id, Account__r.First_Name__c, Account__r.Middle_Name__c, 
                                      Account__r.Last_Name__c, Account__r.Passport_Number__c,Project__r.Business_Unit__c,
                                      Project__c, Project__r.Name, Project__r.Service_Charges__c, Project__r.Unit_Type__c,
                                      Account__r.Address_Line_1__c, Inventory__r.Gross_Area__c
                                      FROM Sales_Booking__c WHERE Id = :recordId];
        
        firstName = sbs[0].Account__r.First_Name__c;
        middleName = sbs[0].Account__r.Middle_Name__c;
        lastName = sbs[0].Account__r.Last_Name__c;
        projectName = sbs[0].Project__r.Name;
        grossArea = String.valueOf(sbs[0].Inventory__r.Gross_Area__c);
        businessUnit = sbs[0].Project__r.Business_Unit__c;
        unitType = sbs[0].Project__r.Unit_Type__c;
        passportNumber = sbs[0].Account__r.Passport_Number__c;
        AddressLine1 = sbs[0].Account__r.Address_Line_1__c;
        serviceCharges = String.valueOf(sbs[0].Project__r.Service_Charges__c);
        
        List<Customer_Unit__c> cus = [SELECT Id, Name, Project__r.Name, Project__r.Unit_Type__c
                                      FROM Customer_Unit__c
                                      WHERE Project__c = :sbs[0].Project__c];
        
        //customerUnitName = ' & ' + cus[0].Name;
        customerUnitName = cus[0].Name;
        
        
        List<Other_Charges__c> ocs = [SELECT Id, Project__r.Name, Charges_Name__c, Price_Number__c
                                      FROM Other_Charges__c
                                      WHERE Project__c = :sbs[0].Project__c
                                      AND Charges_Name__c = 'Handover Charges'];

        if(!ocs.isEmpty())
            handOverCharges = String.valueOf(ocs[0].Price_Number__c);
        
        ppWrap = new List<PaymentPlanWrapper> ();
        
        Integer index = 1;
        // iterate Payment_Plans
        for(Payment_Plan__c pp : [SELECT Id, Start_Date__c FROM Payment_Plan__c WHERE Project__c = :sbs[0].Project__c]) {
            ppWrap.add(new PaymentPlanWrapper(index, String.valueOf(pp.Start_Date__c), '1'));
            index++;
        }
        // iterate Payment_Plans
        for(Payment_Line_Item__c pp : [SELECT Id, Payment_Date__c FROM Payment_Line_Item__c WHERE Customer_Unit__c = :customerUnitName]) {
            ppWrap.add(new PaymentPlanWrapper(index, String.valueOf(pp.Payment_Date__c), '1'));
            index++;
        }*/
    }
    
    public class PaymentPlanWrapper {
        public String installment {get;set;}
        public String planDate {get;set;}
        public String planAmount {get;set;}
        
        public PaymentPlanWrapper(String installment, String planDate, String planAmount) {
            this.installment = installment;
            this.planDate = planDate;
            this.planAmount = planAmount;
        }
    }
}