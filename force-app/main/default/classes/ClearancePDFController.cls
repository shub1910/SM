/**
* @File Name : ClearancePDFController.cls
* @Description : controller for Clearance PDF VF page
* @Author : Amar Mishra
* @Last Modified By :
* @Last Modified On : July 15, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | July 15, 2025 |   | Initial Version
* 1.1 | 29-10-2025    | Adarsh | Updating for Resale
**/

public class ClearancePDFController {
    public ClearanceWrapper clearance { get; private set; }
    public String formattedTodayDate {
        get {
            //return Date.today().format('dd/MM/yyyy');
            return Datetime.newInstance(Date.today(), Time.newInstance(0,0,0,0)).format('dd/MM/yyyy');
        }
    }
    
    public ClearancePDFController() {
        Id salesBookingId = ApexPages.currentPage().getParameters().get('id');
        if (salesBookingId == null) {
            clearance = new ClearanceWrapper();
            return;
        }
        
        // Query Sales Booking with related Customer Unit and Other Charges
        Sales_Booking__c salesBooking = [SELECT Id, Account__c,Account__r.Name, SPA_Signed_by_Final_Authority__c,Project_Name__c, 
                                         Selling_Price__c, Title_deed_charges_paid__c, Service_Charges_received__c, 
                                         Pre_Title_Deed_Charges__c, Penalty_1500_Waived__c, Hand_over_charges__c, 
                                         (SELECT Id, Name, Unit_Type__c, Admin_fee__c, DLD_Fee_Number__c, 
                                         Selling_price_with_Regis_fee_and_VAT__c, Typology__c, Total_Overdue_Amount__c, 
                                         Realise_Collection__c,Selling_Price_Inclusive_VAT__c,Discount_Amount_Number__c, 
                                         (SELECT Id, Charges_Name__c, Amount__c FROM Customer_unit_Other_charges__r),
                                         (SELECT id,Transaction_Type_Name__c,Is_Accelerated_Payment__c,Due_Amount_Inclusive_VAT__c 
                                         FROM Invoices__r where Invoice_Category__c = 'Actual' AND Cancelled__c = false),
                                         (SELECT id,Debit_Amount_Number__c FROM Debit_Memos__r WHERE Transaction_Type__c = 'Penalty' AND 
                                         Cancelled__c = false AND Debit_Memo_Category__c = 'Actual') 
                                         FROM Customer_Units__r LIMIT 1) FROM Sales_Booking__c WHERE Id = :salesBookingId LIMIT 1 ];

        clearance = new ClearanceWrapper(salesBooking);
    }
    
    public class ClearanceWrapper {
        public String CustomerName { get; set; }
        public String ProjectName { get; set; }
        public String PropertyName { get; set; }
        public Decimal PropertyPrice { get; set; }
        public String UnitType { get; set; }
        public Decimal OqoodFee { get; set; }
        public Decimal AdminFee { get; set; }
        public Decimal TotalBookingValue { get; set; }
        public Decimal RealizedCollection { get; set; }
        public Decimal RealizedPercentage { get; set; }
        public Date PreparedDate { get; set; }
        public Date ReviewedDate { get; set; }
        public Date VerifiedDate { get; set; }
        public Boolean OriginalSignedSPA { get; set; }
        public Decimal AllOutstandingCleared { get; set; }
        public Decimal AccountsClearanceOnSOA { get; set; }
        public Decimal TitleDeedChargesPaid { get; set; }
        public Decimal ServiceChargesReceived { get; set; }
        public Decimal PreTitleDeedCharges { get; set; }
        public Decimal PenaltyWaived { get; set; }
        public Decimal HandOverCharges { get; set; }
        public Decimal nocCharges { get; set; } //v1.1
        public Decimal acceleratedPayPlan {get; set;} //v1.1
        
        public List<ChecklistItem> ChecklistItems { get; set; }
        
        public ClearanceWrapper() {
            // default constructor
            ChecklistItems = new List<ChecklistItem>();
        }
        
        public ClearanceWrapper(Sales_Booking__c sb) {
            CustomerName = sb.Account__r.Name;
            ProjectName = sb.Project_Name__c;
            
            ChecklistItems = new List<ChecklistItem>{
                new ChecklistItem('Original Signed SPA- Completed', sb.SPA_Signed_by_Final_Authority__c, null)
                    
                    };
                        
                        if (sb.Customer_Units__r != null && !sb.Customer_Units__r.isEmpty()) {
                            Customer_Unit__c cu = sb.Customer_Units__r[0];
                            PropertyName = cu.Name;
                            PropertyPrice = sb.Selling_Price__c;
                            UnitType = cu.Unit_Type__c; //Venkatesh
                            //UnitType = cu.Typology__c;
                            OqoodFee = cu.DLD_Fee_Number__c;
                            AdminFee = cu.Admin_Fee__c;
                            TotalBookingValue = cu.Selling_price_with_Regis_fee_and_VAT__c;
                            OriginalSignedSPA = sb.SPA_Signed_by_Final_Authority__c;
                            AllOutstandingCleared = cu.Total_Overdue_Amount__c!=0? cu.Total_Overdue_Amount__c:0;
                            //AccountsClearanceOnSOA = cu.acc
                            //TitleDeedChargesPaid = sb.Title_deed_charges_paid__c!=0? sb.Title_deed_charges_paid__c:0; //v1.1
                            //ServiceChargesReceived = sb.Service_Charges_received__c!=0? sb.Service_Charges_received__c:0; //v1.1
                            //PreTitleDeedCharges = sb.Pre_Title_Deed_Charges__c!=0? sb.Pre_Title_Deed_Charges__c:0; //v1.1
                            //PenaltyWaived = sb.Penalty_1500_Waived__c!=0? sb.Penalty_1500_Waived__c:0; //v1.1
                            //HandOverCharges = sb.Hand_over_charges__c!=0? sb.Hand_over_charges__c:0; //v1.1
                            
                            RealizedCollection = cu.Realise_Collection__c;

                            //v1.1 start
                            AccountsClearanceOnSOA = 0;
                            AccountsClearanceOnSOA += cu.Realise_Collection__c != null ? cu.Realise_Collection__c : 0;
                            AccountsClearanceOnSOA += cu.Discount_Amount_Number__c != null ? cu.Discount_Amount_Number__c : 0;

                            nocCharges = 0;
                            ServiceChargesReceived = 0;
                            TitleDeedChargesPaid = 0;
                            PreTitleDeedCharges = 0;
                            PenaltyWaived = 0;
                            HandOverCharges = 0;
                            acceleratedPayPlan = 0;

                            for(Invoice__c inv : cu.Invoices__r){
                                Decimal dueAmountIncVAT = inv.Due_Amount_Inclusive_VAT__c != null ? inv.Due_Amount_Inclusive_VAT__c : 0;
                                if(Constants.CLEARANCE_PDF_NOC_TT.equalsIgnoreCase(inv.Transaction_Type_Name__c)){
                                    nocCharges += dueAmountIncVAT;
                                }
                                if(Constants.CLEARANCE_PDF_SERVCHARG_TT.equalsIgnoreCase(inv.Transaction_Type_Name__c)){
                                    ServiceChargesReceived += dueAmountIncVAT;
                                }
                                if(Constants.CLEARANCE_PDF_NOCTD_TT.equalsIgnoreCase(inv.Transaction_Type_Name__c)){
                                    TitleDeedChargesPaid += dueAmountIncVAT;
                                }
                                if(Constants.CLEARANCE_PDF_NOCPTD_TT.equalsIgnoreCase(inv.Transaction_Type_Name__c)){
                                    PreTitleDeedCharges += dueAmountIncVAT;
                                }
                                if(Constants.CLEARANCE_PDF_HOI_TT.equalsIgnoreCase(inv.Transaction_Type_Name__c)){
                                    HandOverCharges += dueAmountIncVAT;
                                }
                                if(Constants.CLEARANCE_PDF_PPI_TT.equalsIgnoreCase(inv.Transaction_Type_Name__c) && inv.Is_Accelerated_Payment__c){
                                    acceleratedPayPlan += dueAmountIncVAT;
                                }
                            }

                            for(Debit_Memo__c dm : cu.Debit_Memos__r){
                                PenaltyWaived += dm.Debit_Amount_Number__c != null ? dm.Debit_Amount_Number__c : 0;
                            }
                            //v1.1 end

                            if(cu.Realise_Collection__c != null && cu.Selling_Price_Inclusive_VAT__c != null && cu.Admin_Fee__c != null && cu.DLD_Fee_Number__c != null){
                                RealizedPercentage = (cu.Realise_Collection__c * (cu.Selling_Price_Inclusive_VAT__c + cu.Admin_Fee__c + cu.DLD_Fee_Number__c))/100;
                            } else {
                                RealizedPercentage = null;
                            }
                            //RealizedPercentage = later;
                            
                            RealizedPercentage = getRevisedPercentage(cu);
                            
                            if (cu.Customer_unit_Other_charges__r != null) {
                                for (Customer_Unit_Other_Charges__c charge : cu.Customer_unit_Other_charges__r) {
                                    if (charge.Charges_Name__c == 'Registration Fees' || charge.Charges_Name__c == 'Oqood Transaction Fee') {
                                        OqoodFee = charge.Amount__c;
                                    }else if (charge.Charges_Name__c == 'Administration Fees') {
                                        AdminFee = charge.Amount__c;
                                    }
                                }
                            }
                        }
        }
    }
    public class ChecklistItem {
        public String Description { get; set; }
        public Boolean Obtained { get; set; }
        public Decimal Amount { get; set; } 
        
        public ChecklistItem(String descrip, Boolean obtained, Decimal amount) {
            Description = descrip;
            Obtained = obtained;
            Amount = amount;
        }
    }
    
    //Venkatesh - Realize percentage in PDF
    public static Decimal getRevisedPercentage(Customer_Unit__c cu) {
        // Create an instance of ApexPages.StandardController, passing the sObject record
        ApexPages.StandardController sc = new ApexPages.StandardController(cu);
        SOAController con = new SOAController(sc);
   
        return ((con.RealizedCollections / con.toalCollectableAmount) * 100)?.setScale(2);

    }
    
}