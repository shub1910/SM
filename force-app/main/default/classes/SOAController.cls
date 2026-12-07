public without sharing class SOAController {
    
    public List<Invoice_Item__c > invoiceItemList { get; set; }
    public Map<Id,List<Credit_Memo__c>> invoiceCreditMemoMap { get; set; }
    public Map<Id,List<Credit_Memo__c>> invoiceOtherCreditMemoMap { get; set; }
    public Map<Id,List<Fund_transfer_Unit__c>> cuFundTransferMap { get; set; }
    public List<Payment_Line_Item__c> paymentLineItemList { get; set; }
    public List<unAppliedReceiptsWrapper> unappliedReceipts { get; set; }
    public List<paymentLineItemWrapper> paymentLineItems { get; set; }
    public List<ReleaseReceiptWrapper> releaseReceipts { get; set; }
    public List<creditMemoWrapper> creditMemoFT { get; set; }
    public List<debitMemoWrapper> debitMemoFT { get; set; }
    public List<debitMemoWrapper> debitMemoRF { get; set; }
    public List<PDCReceiptsWrapper> pdcReceiptsList { get; set; }
    public list<invoiceWrapper> invoiceOtherChargesList{get; set;}
    public List<Invoice_Item__c> otherCharges { get; set; }
    public List<Receipt__c> refundReceipt { get; set; }
    public List<Debit_Memo__c> refundDebitMemo { get; set; }
    public List<Debit_Memo__c> penaltyDebitMemo { get; set; }
    public List<Debit_Memo__c> debitMemoList { get; set; }
    public List<Credit_Memo__c> creditMemoList { get; set; }
    public List<Invoice__c> InvoiceList { get; set; }
    public Date Today { get { return Date.today(); }}
    public Buyer__c buyer {get; set;}
    public String operatingUnitName {get;set;}
    public String address1 {get;set;}
    public Decimal advanceAmount {get;set;}
    public Decimal unappledAdvAmt {get;set;}
    public Decimal penaltyOnPLI {get;set;}
    public Decimal balanceToPayAmount {get;set;}
    public Decimal receiptAmountNumber {get;set;}
    public List<Invoice__c> advanceInvoiceItemList { get; set; }
    public List<Invoice__c> balanceInvoiceItemList { get; set; }
    public List<Invoice__c> invoices {get; set;}
    public List<PDC__c> pdcs {get; set;}
    public Customer_Unit__c customerUnit {get; set;}
    public List<Other_Charges__c> charges {get; set;}
    public List<Customer_Unit_Other_Charges__c> cuOtherCharges {get; set;}
    public List<Invoice__c> advanceInvoices { get; set; }
    public List<Invoice__c> actualInvoices { get; set; }
    public List<Receipt__c> unappliedReceipt {get; set;}
    public List<Receipt__c> releaseReceipt {get; set;}
    public string buyerName{ get; set;}
    public string existingOracleBookingNumber{ get; set;}
    public String country{get;set;}
    public Decimal invPenaltyAmountdue {get; set;}
    public Decimal totalCUotherChargesAmount {get; set;}
    public Decimal advInvoiceAdminFee {get; set;}
    public Decimal advInvoiceOqoodFee {get; set;}
    public Decimal actualInvoiceAdminFee {get; set;}
   
    public Decimal advInvoiceOtherCharges {get; set;}
    
    public Decimal actualInvoicePaidOtherCharges {get; set;}
    public Decimal actualInvoiceDueOtherCharges {get; set;}
    public Decimal actualInvoiceBalOtherCharges {get; set;}
    
    public Decimal actualInvoiceDueOqoodFee {get; set;}
    public Decimal actualInvoicePaidOqoodFee {get; set;}
    public Decimal actualInvoiceBalOqoodFee {get; set;}
   
    public Decimal actualInvoiceDueAdminFee {get; set;}
    public Decimal actualInvoicePaidAdminFee {get; set;}
    public Decimal actualInvoiceBalAdminFee {get; set;}
    
    public Decimal totalUnappliedAmount {get; set;}
    public String jointBuyerNamesString {get; set;}
    public Integer serialNo { get; set; }
    public Integer counter { get; set; }
    public Decimal totalDueAmount {get; set;}
    public Decimal totalPaidAmount  {get; set;}
    public Decimal totalBalAmount  {get; set;}
    public Decimal totalReleaseReceiptsAmount  {get; set;}
    public Decimal grandtotalReceiptsAmount  {get; set;}
    public Decimal futureInvoiceDueAmount {get; set;}
    public Decimal futureInvoicePaidAmount {get; set;}
    public Decimal futureInvoiceBalanceDue {get; set;}
    public Decimal futureInstallmentDueAmount {get; set;}
    public Decimal futureInstallmentPaidAmount {get; set;}
    public Decimal futureInstallmentBalanceDue {get; set;}
    public String invoiceStatus {get; set;}
    public Decimal totalofInstallments {get; set;}
    public Decimal totalofInstallmentsBalToPay {get; set;}
    public Decimal totalofInstallmentsIncVat {get; set;}
    public Decimal totalVat {get; set;}
    public Decimal totalPenalty {get; set;}
    public Decimal totalReceivedAmount {get; set;}
    public Decimal totalOverDueAmount {get; set;}
    public Decimal overDueAmount {get; set;}
    public Decimal refundAmountReceipt {get; set;}
    public Decimal actualInvoicePaid {get; set;}
    public Decimal actualInvoiceDue {get; set;}
    public Decimal actualInvoiceBal {get; set;}
    public Decimal dueAmount {get; set;}
    public Decimal duePaid {get; set;}
    //public Decimal dueBalance {get; set;}
    public Integer daysDifference {get; set;}
    public Integer pdcChecueHeldCount {get; set;}
    public Integer unClearedChequeCount {get; set;}
    public Integer pdcChecueBouncedCount {get; set;}
    public Decimal pdcChecueBouncedAmount {get; set;}
    //public Decimal pendingCollection {get; set;}
    //public Decimal pendingCollectionBal {get; set;}
    public Decimal penaltyPaid {get; set;}
    public Decimal penaltyDue {get; set;}
    public Decimal penaltyBal {get; set;}
    public Decimal invPenaltyAppliedAmount {get; set;}
    public Decimal invPenaltyAmount {get; set;}
    public Decimal tempvar {get; set;}
    public Decimal creditMemoAmount {get; set;}
    public Decimal creditMemoAmount_ft {get; set;}
    //public Decimal debitMemoAmount {get; set;}
    public Decimal totalAdjustedAmount {get; set;}
    public Decimal totalRefundAmount {get; set;}
    public Decimal balDueCollection {get; set;}
    public Decimal unrealizeCollection {get; set;}
    public Decimal balDueCollectionOther {get; set;}
    public Decimal fundTransferamount {get; set;}
    public Decimal toalCollectableAmount {get; set;}
    public Decimal toalDueAmount {get; set;}
    
    public String BussinessName {get;set;}
    public String BussinessName_part1 {get;set;}
    public String BussinessName_part2 {get;set;}    
    
    public Decimal TotalInstallmentsDue {get; set;}   
    public Decimal TotalInstallmentsPaid {get; set;}   
    public Decimal TotalInstallmentsBal {get; set;}   
    
    public Decimal SellingPriceVAT {get; set;}    
    public Date SaleDate {get; set;}
    
    public Decimal futureInstallmentsAmount {get; set;}    
    public Decimal RealizedCollections {get; set;}     
    public Decimal TotalCollections {get; set;}      
    public Decimal PendingCollections {get; set;} 
    
    public Decimal PremiumFinishTotalAmount {get; set;} 
    public Decimal PremiumFinishDueAmount {get; set;} 
    public Decimal PremiumFinishPaidAmount {get; set;} 
    public Decimal PremiumFinishBalanceDue {get; set;} 
    public Decimal PremiumFinishTotalAmountPaymentTerm {get; set;} 
    public Decimal PremiumFinishDueAmountPaymentTerm {get; set;} 
    public Decimal PremiumFinishPaidAmountPaymentTerm {get; set;} 
    public Decimal PremiumFinishBalanceDuePaymentTerm {get; set;}
    public Decimal PremiumFinishDueAmountOverallPT {get; set;} 
    public Decimal PremiumFinishPaidAmountOverallPT {get; set;} 
    public Decimal PremiumFinishBalanceDueOverallPT {get; set;} 
    
    
    public Decimal DiscountAllowed {get; set;}     
    public Decimal vatPercent {get; set;} 

    public Boolean oqoodAdjustedUsingCreditMemo {get; set;} 
    public Boolean adminAdjustedUsingCreditMemo {get; set;} 

    public Decimal amountWithoutOqoodAndAdminFee {get; set;}
    public String SignatureEmail { get; set; }
    
    public map<id, PDC__c> recPDCMap = new map<id, PDC__c>();
    public Map<ID,Debit_Memo__c> LPF_invId_debit_PenaltyMap = new Map<ID,Debit_Memo__c>();
    
    public Double offset{get{
        Timezone tz = UserInfo.getTimeZone();
        return tz.getOffset(DateTime.now()) / (1000 * 3600 * 24.0);//milliseconds to day
    }}
    public SOAController(ApexPages.StandardController controller) {
        fundTransferamount= 0;
        balDueCollectionOther =0 ;
        unrealizeCollection = 0;
        balDueCollection =0 ;
        totalAdjustedAmount = 0;
        totalRefundAmount = 0;
        creditMemoAmount = 0;
        creditMemoAmount_ft = 0;
        //debitMemoAmount = 0;
        invPenaltyAppliedAmount=0;
        penaltyPaid=0;
        penaltyDue=0;
        penaltyBal=0;
        invPenaltyAmount = 0 ;
        tempvar =0;
        totalBalAmount = 0;
        pdcChecueBouncedCount = 0;
        pdcChecueBouncedAmount=0;
        pdcChecueBouncedAmount = 0;
        pdcChecueHeldCount = 0 ;
        unClearedChequeCount = 0;
        daysDifference = 0 ;
        dueAmount =0;
        duePaid =0;
        invPenaltyAmountdue = 0 ;
        unappledAdvAmt = 0.0;
        totalCUotherChargesAmount = 0;
        
        advInvoiceAdminFee = 0;
        actualInvoiceAdminFee = 0;
        actualInvoiceDueAdminFee = 0;
        actualInvoiceBalAdminFee = 0;
        actualInvoicePaidAdminFee =0;
        
        advInvoiceOqoodFee = 0;
        //actualInvoiceOqoodFee = 0;
        actualInvoiceBalOqoodFee = 0;
        actualInvoicePaidOqoodFee = 0;
        actualInvoiceDueOqoodFee = 0;
        
        advInvoiceOtherCharges = 0;
        actualInvoicePaidOtherCharges = 0;       
        actualInvoiceDueOtherCharges = 0;        
        actualInvoiceBalOtherCharges = 0;
        
        futureInstallmentBalanceDue = 0 ;
        futureInstallmentPaidAmount = 0 ;
        futureInstallmentDueAmount = 0 ;
        
        penaltyOnPLI = 0 ;
        actualInvoicePaid = 0;
        actualInvoiceBal = 0;
        actualInvoiceDue = 0;
        totalUnappliedAmount = 0;
        totalofInstallments = 0 ;
        totalofInstallmentsIncVat = 0 ;
        totalVat = 0 ;
        totalPenalty = 0 ;
        totalReceivedAmount = 0 ;
        totalOverDueAmount = 0 ;
        overDueAmount=0;
        refundAmountReceipt=0;
        totalofInstallmentsBalToPay = 0;
        Date todayDate = System.today();
        List<Id> invoiceIdSet = new List<Id>();
        invoiceCreditMemoMap = new Map<Id,List<Credit_Memo__c>>();
        releaseReceipts = new  List<ReleaseReceiptWrapper>();
        unappliedReceipts = new List<unAppliedReceiptsWrapper>();
        paymentLineItems = new List<paymentLineItemWrapper>  ();
        invoiceOtherChargesList = new list<invoiceWrapper> ();
        debitMemoFT  = new List<debitMemoWrapper> ();
        debitMemoRF = new List<debitMemoWrapper> ();
        creditMemoFT = new List<creditMemoWrapper>  ();
        pdcReceiptsList = new List<PDCReceiptsWrapper>();
        invoiceOtherCreditMemoMap = new Map<Id,List<Credit_Memo__c>>();
        cuFundTransferMap = new Map<Id,List<Fund_transfer_Unit__c>> ();
        charges = new List<Other_Charges__c> ();
        cuOtherCharges = new List<Customer_Unit_Other_Charges__c>();
        unappliedReceipt = new List<Receipt__c>();
        releaseReceipt = new List<Receipt__c>();
        refundReceipt= new List<Receipt__c>();
        refundDebitMemo = new List<Debit_Memo__c> (); 
        penaltyDebitMemo = new List<Debit_Memo__c> (); 
        debitMemoList = new List<Debit_Memo__c>  ();
        creditMemoList = new List<Credit_Memo__c> (); 
        invoices = new List<Invoice__c>();
        pdcs = new List<PDC__c>();
        List<String> jointBuyerNames = new List<String>();
        String recordId;
        Id salesBookingId;
        List<Advance__c> unappliedAdvanceList;
        List<Receipt__c> unappliedReceiptsList;
        List<Credit_Memo__c> unappliedCreditMemo;
        recordId = controller.getId();
        List<Buyer__c> Buyers;
        serialNo=0;
        counter =0 ;
        totalDueAmount = 0;
        totalPaidAmount = 0;
        totalReleaseReceiptsAmount = 0;
        grandtotalReceiptsAmount = 0;
        
        futureInvoiceDueAmount = 0;
        futureInvoicePaidAmount = 0;
        futureInvoiceBalanceDue = 0;
        toalCollectableAmount=0;
        
        BussinessName='';
        BussinessName_Part1='';
        BussinessName_Part2='';
        
        SellingPriceVAT=0;
        SaleDate=Date.Today();
        TotalInstallmentsDue=0;
        TotalInstallmentsPaid=0;
        TotalInstallmentsBal=0;
        futureInstallmentsAmount = 0;
        TotalCollections = 0;
        PendingCollections=0;
        
        PremiumFinishDueAmount=0;
        PremiumFinishPaidAmount=0;
        PremiumFinishBalanceDue=0;
        PremiumFinishTotalAmount=0;
        PremiumFinishTotalAmountPaymentTerm=0;
        PremiumFinishDueAmountPaymentTerm=0;
        PremiumFinishPaidAmountPaymentTerm=0;
        PremiumFinishBalanceDuePaymentTerm=0;
        PremiumFinishDueAmountOverallPT=0;
        PremiumFinishPaidAmountOverallPT=0;
        PremiumFinishBalanceDueOverallPT=0;
        
        DiscountAllowed=0;
        vatPercent = 0;
        receiptAmountNumber = 0;

        oqoodAdjustedUsingCreditMemo = false;
        adminAdjustedUsingCreditMemo = false;
        amountWithoutOqoodAndAdminFee = 0;
        this.SignatureEmail = System.Label.SamanaSignatureEmail;
        
        Set<Id> invoiceIds = new Set<Id>();
        
        
        if(recordId != null) {
            
            //Customer Unit Details:
            {
                customerUnit = [SELECT Id,Name,Customer_Code__c,Account__c,Account__r.Name,Collected_Amount__c,Sales_Booking__r.Discount_Amount__c,Penalty_Amount__c,Project__c,Project__r.Name,Unit_Type__c,Other_Charges_Number__c,Sales_Booking__r.Existing_Oracle_Sales_Booking_No__c,Sales_Booking__r.Name,
                                Sales_Booking__r.SPA_Execution_Date__c,Sales_Booking__r.CreatedDate,Paid_Installment_Amount__c,SPA_Execution_Date__c,Registration_Fees_Number__c,Outstanding_Amount_for_Installment__c,VAT_Usages_Type__c,Sales_Booking__r.SB_Number__c,Un_Realized_Collection_PDCs__c,Un_Realized_Collection_DDS__c,
                                VAT_Amount__c,Selling_Price_Inclusive_VAT__c,Sales_Booking__c,Outstanding_Amont__c,Selling_Price_Number__c,Sales_Booking__r.Project__c,
                                Total_Invoiced_Amount__c,Total_Due_Invoices__c,Discount_Amount_Number__c,Paid_Amount__c,Balance_to_Pay__c,Inventory__r.Unit_Code__c,Sales_Booking__r.Deal_Submission_Date__c,
                                Project__r.Assignment_Fee_Off_Plan__c,Project__r.Operating_Unit__r.name,Project__r.Operating_Unit__r.Name_Part1__c,Project__r.Operating_Unit__r.Name_Part2__c,(Select Id,Charges_Name__c,Amount__c from Customer_Unit_Other_Charges__r),(Select id,source_Customer_Unit__c,source_Customer_Unit__r.Sales_Booking__c,customer_Unit__r.Sales_Booking__c from Fund_transfer_Units1__r)
                                FROM Customer_Unit__c WHERE Id =:recordId];
                
                
                if(customerUnit != null){
                    
                    BussinessName=customerUnit.Project__r.Operating_Unit__r.name;
                    BussinessName_Part1=customerUnit.Project__r.Operating_Unit__r.Name_Part1__c;
                    BussinessName_Part2=customerUnit.Project__r.Operating_Unit__r.Name_Part2__c;
                    
                    saleDate = customerUnit.Sales_Booking__r.Deal_Submission_Date__c;//.format('dd/MM/yyyy');
                    SellingPriceVAT = customerUnit.Selling_Price_Inclusive_VAT__c;
                    
                    if(customerUnit.Selling_Price_Number__c!=null && customerUnit.VAT_Usages_Type__c=='Commercial')
                        vatPercent = (customerUnit.Selling_Price_Number__c*5)/100;
                    else
                        vatPercent = 0;
                    
                    // Added by me
                    salesBookingId = customerUnit.Sales_Booking__c;
                    existingOracleBookingNumber = customerUnit.Sales_Booking__r.Name != null ? customerUnit.Sales_Booking__r.Name : '';
                    
                    if(customerUnit.Sales_Booking__r.Existing_Oracle_Sales_Booking_No__c!=null){
                        existingOracleBookingNumber = existingOracleBookingNumber +' / ' + customerUnit.Sales_Booking__r.Existing_Oracle_Sales_Booking_No__c;
                    }
                    system.debug('salesBookingId'+salesBookingId);
                    
                    if(salesBookingId != null) {
                        
                        Buyers = [SELECT Primary_Party__c,Title__c,Name, Account__c, Account__r.name,Mobile__c,Mobile_Country_Code__c,Country_Code__c,Email__c, Address_Line_1__c,Address_Line_2__c,City__c,Postal_Code__c,Country_of_Residence__c 
                                  FROM Buyer__c 
                                  WHERE Buyer__c.Sales_Booking__c =: salesBookingId
                                  AND Status__c = 'Active'];
                        
                        if(Buyers != null && Buyers.size() > 0) {
                            
                            for (Buyer__c buyer : Buyers) {
                                if (buyer.Primary_Party__c == false ) {
                                    if(buyer.Account__c!=null)
                                        jointBuyerNames.add(buyer.Account__r.name);
                                    else if (buyer.Name!=null)
                                        jointBuyerNames.add(buyer.Name);
                                }
                                if(buyer.Primary_Party__c == true)
                                    this.buyer = buyer;
                            }
                            
                            if(this.buyer!= null ){
                                
                                if(this.buyer.Account__c!= null ){
                                     buyerName = this.buyer.Account__r.Name;
                                }else if(this.buyer.Name != null && this.buyer.Name != ''){
                                    if(containsEnglishLetters(this.buyer.Name)) {
                                        buyerName = this.buyer.Name;
                                    }else {
                                        //Assuming as an arabic name
                                        buyerName = this.buyer.Name.reverse();
                                    }
                                }
                            }
                            
                        }
                    }
                    jointBuyerNamesString = String.join(jointBuyerNames, ', ');
                    
                    if(buyerName==null){
                        buyerName =customerUnit.Account__r.Name;
                    }
                    
                }
            }
            
                       
            //1. debit note: 
            {
                LPF_invId_debit_PenaltyMap = new Map<ID,Debit_Memo__c>();
                Decimal ActualPenaltyAmount=0;
                
                debitMemoList = [Select id,Customer_Unit__c,Invoice__c,Transaction_Type__c,Debit_Memo_Date__c,Sales_Booking__r.Name,Debit_Amount_Number__c,Debit_Memo_Amount_Project_Currency__c,Applied_Amount_Number__c,Unapplied_Amount__c,Debit_Memo_Type__c,Debit_Memo_Category__c,OraclePaymentStatus__c  from Debit_Memo__c Where  waived_off__c=false and cancelled__c=false and Customer_Unit__c=:recordId ];
                if(debitMemoList != null && debitMemoList.size() > 0){
                    for(Debit_Memo__c dbm:debitMemoList){
                        
                        if(dbm.Debit_Memo_Type__c == 'Fund Transfer' && dbm.Debit_Memo_Category__c=='Actual'){
                            fundTransferamount +=dbm.Debit_Amount_Number__c != null?dbm.Debit_Amount_Number__c : 0 ;
                            
                            debitMemoWrapper dmWrapper =new debitMemoWrapper();
                            dmWrapper.debitMemoDate = dbm.Debit_Memo_Date__c;
                            dmWrapper.debitMemoType = dbm.Debit_Memo_Type__c;
                            dmWrapper.transactionType = dbm.Transaction_Type__c;
                            dmWrapper.debitAmountNumber =dbm.Debit_Amount_Number__c;
                            
                            debitMemoFT.add(dmWrapper);
                            
                        }
                        
                        if(dbm.Debit_Memo_Type__c == 'Customer Refund' && dbm.Debit_Memo_Category__c=='Actual'){
                            totalRefundAmount +=dbm.Debit_Amount_Number__c != null?dbm.Debit_Amount_Number__c : 0 ;
                            
                            debitMemoWrapper dmWrapper =new debitMemoWrapper();
                            dmWrapper.debitMemoDate = dbm.Debit_Memo_Date__c;
                            dmWrapper.debitMemoType = dbm.Debit_Memo_Type__c;
                            dmWrapper.transactionType = dbm.Transaction_Type__c;
                            dmWrapper.debitAmountNumber =dbm.Debit_Amount_Number__c;
                            
                            debitMemoRF.add(dmWrapper);
                        }                        
                        
                        if(dbm.Debit_Memo_Type__c != null && dbm.Debit_Memo_Type__c?.containsIgnoreCase('Penalty') ){// == 'Penalty On Late Payment' || dbm.Debit_Memo_Type__c == 'Penalty On Cheque Return'){
                            
                            if(dbm.Debit_Memo_Type__c=='Penalty On Late Payment' && dbm.Invoice__c !=null){
                                //LPF_invId_debit_PenaltyMap.put(dbm.Invoice__c,dbm);  
                                if (LPF_invId_debit_PenaltyMap.containsKey(dbm.Invoice__c)) {
                                    Debit_Memo__c existing = LPF_invId_debit_PenaltyMap.get(dbm.Invoice__c);
                                    existing.Debit_Amount_Number__c = existing.Debit_Amount_Number__c != null ? existing.Debit_Amount_Number__c : 0;
                                    existing.Applied_Amount_Number__c =  existing.Applied_Amount_Number__c != null ?  existing.Applied_Amount_Number__c : 0;
                                    
                                    existing.Debit_Amount_Number__c    += dbm.Debit_Amount_Number__c != null ? dbm.Debit_Amount_Number__c : 0;
                                    existing.Applied_Amount_Number__c  += dbm.Applied_Amount_Number__c != null ? dbm.Applied_Amount_Number__c : 0;
                                    LPF_invId_debit_PenaltyMap.put(dbm.Invoice__c, existing);
                                } else {
                                    LPF_invId_debit_PenaltyMap.put(dbm.Invoice__c, dbm);
                                }                              
                                invPenaltyAmount += dbm.Debit_Amount_Number__c !=null ? dbm.Debit_Amount_Number__c : 0;
                                invPenaltyAppliedAmount += dbm.Applied_Amount_Number__c !=null ? dbm.Applied_Amount_Number__c : 0;                                
                                invPenaltyAmountdue += dbm.Unapplied_Amount__c !=null ? dbm.Unapplied_Amount__c : 0;
                                
                                penaltyPaid += dbm.Applied_Amount_Number__c != null ? dbm.Applied_Amount_Number__c : 0;
                                penaltyDue += dbm.Debit_Amount_Number__c != null ? dbm.Debit_Amount_Number__c : 0;
                                penaltyBal += dbm.Unapplied_Amount__c != null ? dbm.Unapplied_Amount__c : 0;
                            }else if(dbm.Debit_Memo_Type__c!='Penalty On Late Payment'){
                                penaltyPaid += dbm.Applied_Amount_Number__c != null ? dbm.Applied_Amount_Number__c : 0;
                                penaltyDue += dbm.Debit_Amount_Number__c != null ? dbm.Debit_Amount_Number__c : 0;
                                penaltyBal += dbm.Unapplied_Amount__c != null ? dbm.Unapplied_Amount__c : 0;
                            }
                            
                        }
                        
                    }
                }

                system.debug('fundTransferamount>>'+fundTransferamount);
                system.debug('totalRefundAmount>>'+totalRefundAmount);
            }
            
            
            
            //2.credit Note:
            {
                creditMemoList = [Select id,Customer_Unit__c,Applied_Amount_Number__c,Transaction_Type__c,Credit_Memo_Date__c, Invoice__c, Invoice__r.Cancelled__c,
                                  Sales_Booking__r.Name,Credit_Amount_Number__c,Credit_Memo_Type__c,Credit_Memo_Amount_Project_Currency__c,
                                  RecordType.DeveloperName, Credit_Amount_inclusive_vat__c  from Credit_Memo__c Where cancelled__c=false and Customer_Unit__c=:recordId];
                if(creditMemoList != null && creditMemoList.size() > 0){
                   String labelValue = Label.Credit_Memo_Types_for_SOA;
                   
                    // Convert label string to list
                    List<String> memoTypes = new List<String>();
                    for (String ind : labelValue.split(',')) {
                        memoTypes.add(ind.trim());
                    }
                    for(Credit_Memo__c cdm:creditMemoList){
                        //get fund transfer CMs
                        String cmType = cdm.Credit_Memo_Type__c!=null ? cdm.Credit_Memo_Type__c : '';
                        //if( String.isNotBlank(cmType) && memoTypes.contains(cmType)){
                        if(cdm.RecordType.DeveloperName == 'Applicable' && (!cmType.containsIgnoreCase('Discount') && !cmType.containsIgnoreCase('Penalty'))){
                            creditMemoAmount += cdm.Credit_Amount_Number__c != null ? cdm.Credit_Amount_Number__c :0;
                            
                            creditMemoWrapper cmWrapper =new creditMemoWrapper();
                            cmWrapper.creditMemoDate = cdm.Credit_Memo_Date__c;
                            cmWrapper.creditMemoType = cdm.Credit_Memo_Type__c;
                            cmWrapper.transactionType = cdm.Transaction_Type__c;
                            //cmWrapper.creditAmountNumber =cdm.Credit_Amount_Number__c; - Venkatesh
                            cmWrapper.creditAmountNumber =cdm.Credit_Amount_inclusive_vat__c ;
                            
                            cmWrapper.creditMemoSB = cdm.Sales_Booking__r.Name;
                            creditMemoFT.add(cmWrapper);
                        }
                        if(cdm.RecordType.DeveloperName == 'Adjustable' && cdm.Invoice__c != null && cdm.Invoice__r.Cancelled__c == false){
                            
                            creditMemoWrapper cmWrapper =new creditMemoWrapper();
                            cmWrapper.creditMemoDate = cdm.Credit_Memo_Date__c;
                            cmWrapper.creditMemoType = cdm.Credit_Memo_Type__c;
                            cmWrapper.transactionType = cdm.Transaction_Type__c;
                            cmWrapper.creditAmountNumber =cdm.Credit_Amount_inclusive_vat__c ;
                            
                            cmWrapper.creditMemoSB = cdm.Sales_Booking__r.Name;
                            creditMemoFT.add(cmWrapper);
                        }
                        
                        if(String.isNotBlank(cmType) && cmType.containsIgnoreCase('Discount')){
                            DiscountAllowed += cdm.Credit_Amount_Number__c != null ? cdm.Credit_Amount_Number__c :0;
                        }
                    }
                }
            }
            
            
            
            //3.Invoices:            //Added by Arundhati
            {
                
                actualInvoices = [SELECT Id,Name,Invoice_Description__c,Invoice_Status__c,Invoice_Due_Date__c,Transaction_Type__r.Oracle_Transaction_Type_Name__c,Transaction_Type_Id__c,Invoice_Category__c,Customer_Unit__c,Due_Amount_Inclusive_VAT__c,
                                  Amount_Paid__c ,Due_Amount__c,BalanceToPay__c,Adjusted_Amount__c,Amount_Paid_Including_Adjusted_Amount__c, (select id,Credit_Memo_Type__c,  Credit_Amount_Number__c from  Credit_Memos__r) 
                                  FROM Invoice__c 
                                  WHERE Customer_Unit__c =:recordId 
                                  AND Invoice_Category__c = 'Actual' and Cancelled__c=false
                                  AND (Invoice_Due_Date__c <= Today OR (Amount_Paid__c > 0))
                                   order by Invoice_Due_Date__c];
                
                for (Invoice__c invoice : actualInvoices) {                    
                    
                    if(invoice.Invoice_Due_Date__c > today){
                        
                        futureInstallmentDueAmount += invoice.Due_Amount_Inclusive_VAT__c != null ? invoice.Due_Amount_Inclusive_VAT__c : 0;
                        futureInstallmentPaidAmount += invoice.Amount_Paid_Including_Adjusted_Amount__c != null ? invoice.Amount_Paid_Including_Adjusted_Amount__c : 0;
                        futureInstallmentBalanceDue += (invoice.Due_Amount_Inclusive_VAT__c != null ? invoice.Due_Amount_Inclusive_VAT__c : 0) - (invoice.Amount_Paid_Including_Adjusted_Amount__c != null ? invoice.Amount_Paid_Including_Adjusted_Amount__c : 0);
                     //   totalAdjustedAmount += invoice.Adjusted_Amount__c != null ? invoice.Adjusted_Amount__c : 0;
                    }
                    else{
                        //system.debug('invoice.Invoice_Description__c>>'+invoice.Invoice_Description__c);
                        if(invoice.Invoice_Description__c!=null){
                            if (invoice.Transaction_Type__r.Oracle_Transaction_Type_Name__c=='Admin fee Invoice' || invoice.Invoice_Description__c.containsIgnoreCase('Admin') || invoice.Invoice_Description__c.containsIgnoreCase('Administration')) { //'Admin Fee','Administration Fees'
                                actualInvoiceDueAdminFee += invoice.Due_Amount_Inclusive_VAT__c != null ? invoice.Due_Amount_Inclusive_VAT__c : 0;
                                actualInvoiceBalAdminFee += invoice.BalanceToPay__c != null ? invoice.BalanceToPay__c : 0;
                                actualInvoicePaidAdminFee += invoice.Amount_Paid_Including_Adjusted_Amount__c != null ? invoice.Amount_Paid_Including_Adjusted_Amount__c : 0;
                                totalAdjustedAmount += invoice.Adjusted_Amount__c != null ? invoice.Adjusted_Amount__c : 0;
                                system.debug('admin>>'+actualInvoiceDueAdminFee+'>>'+actualInvoiceBalAdminFee+'>>'+actualInvoicePaidAdminFee);
                                
                            } 
                            else if (invoice.Transaction_Type__r.Oracle_Transaction_Type_Name__c=='Oqood Invoice' ||  invoice.Invoice_Description__c=='Registration Fees' ||invoice.Invoice_Description__c.containsIgnoreCase('Oqood') || invoice.Invoice_Description__c.containsIgnoreCase('Registration')) { //'Oqood Fee' 'Oqood Transaction Fee' , Registration
                                actualInvoiceDueOqoodFee += invoice.Due_Amount_Inclusive_VAT__c != null ? invoice.Due_Amount_Inclusive_VAT__c : 0;
                                actualInvoicePaidOqoodFee += invoice.Amount_Paid_Including_Adjusted_Amount__c != null ? invoice.Amount_Paid_Including_Adjusted_Amount__c : 0;
                                actualInvoiceBalOqoodFee    += invoice.BalanceToPay__c != null ? invoice.BalanceToPay__c : 0;
                                totalAdjustedAmount += invoice.Adjusted_Amount__c != null ? invoice.Adjusted_Amount__c : 0;
                                // actualInvoiceOqoodFee = actualInvoiceOqoodFee + (invoice.Due_Amount_Inclusive_VAT__c != null ? invoice.Due_Amount_Inclusive_VAT__c : 0);
                                system.debug('oqood>>'+actualInvoiceDueOqoodFee+'>>'+actualInvoiceBalOqoodFee+'>>'+(actualInvoiceDueOqoodFee-actualInvoiceBalOqoodFee));
                                
                            } 
                            else if ( invoice.Transaction_Type__r.Oracle_Transaction_Type_Name__c=='Furniture Pack Invoice'|| invoice.Invoice_Description__c.containsIgnoreCase('Premium Finish')|| invoice.Invoice_Description__c.containsIgnoreCase('Premium Furniture Pack')) {                            
                                PremiumFinishDueAmount += invoice.Due_Amount_Inclusive_VAT__c != null ? invoice.Due_Amount_Inclusive_VAT__c : 0;
                                PremiumFinishTotalAmount += invoice.Due_Amount_Inclusive_VAT__c != null ? invoice.Due_Amount_Inclusive_VAT__c : 0;
                                PremiumFinishPaidAmount  += invoice.Amount_Paid_Including_Adjusted_Amount__c != null ? invoice.Amount_Paid_Including_Adjusted_Amount__c : 0;
                                PremiumFinishBalanceDue += invoice.BalanceToPay__c != null ? invoice.BalanceToPay__c : 0;  
                                totalAdjustedAmount += invoice.Adjusted_Amount__c != null ? invoice.Adjusted_Amount__c : 0;
                                system.debug('Premiumfinishcharges>>'+PremiumFinishDueAmount+'>>'+PremiumFinishPaidAmount+'>>'+(PremiumFinishDueAmount-PremiumFinishPaidAmount));
                            } 
                            else if( invoice.Transaction_Type__r.Oracle_Transaction_Type_Name__c!='Payment plan Invoices' &&  (!invoice.Invoice_Description__c.containsIgnoreCase('DP') && !invoice.Invoice_Description__c.containsIgnoreCase('Down') && !invoice.Invoice_Description__c.containsIgnoreCase('Registration') && !invoice.Invoice_Description__c.containsIgnoreCase('Installment') )){
                                
                                actualInvoiceDueOtherCharges += invoice.Due_Amount_Inclusive_VAT__c != null ? invoice.Due_Amount_Inclusive_VAT__c : 0;
                                actualInvoicePaidOtherCharges += invoice.Amount_Paid_Including_Adjusted_Amount__c != null ? invoice.Amount_Paid_Including_Adjusted_Amount__c : 0;
                                actualInvoiceBalOtherCharges += invoice.BalanceToPay__c != null ? invoice.BalanceToPay__c : 0;  
                                totalAdjustedAmount += invoice.Adjusted_Amount__c != null ? invoice.Adjusted_Amount__c : 0;
                                
                                invoiceWrapper invWrapper =new invoiceWrapper();
                                invWrapper.invoiceName = invoice.Name != null ? invoice.Name : '';
                                invWrapper.invoiceDueDate = invoice.Invoice_Due_Date__c ;
                                invWrapper.description = invoice.Invoice_Description__c !=null ? invoice.Invoice_Description__c : '';
                                invWrapper.invoiceAmountNumber = invoice.Due_Amount_Inclusive_VAT__c != null ? invoice.Due_Amount_Inclusive_VAT__c : 0;
                                invWrapper.transactiontype = invoice.Invoice_Description__c != null ? invoice.Invoice_Description__c : '';
                               invoiceOtherChargesList.add(invWrapper);
                            }
                        }
                        
                        
                        if((invoice.Invoice_Status__c == 'Open' || invoice.Invoice_Status__c == 'Partially Paid') && (invoice.Invoice_Description__c?.containsIgnoreCase('DP') || invoice.Invoice_Description__c?.containsIgnoreCase('Admin') || invoice.Invoice_Description__c?.containsIgnoreCase('Oqood') || invoice.Invoice_Description__c?.containsIgnoreCase('Registration') || invoice.Invoice_Description__c == 'Installment' || invoice.Invoice_Description__c == 'Installment Invoice')){
                            balDueCollection +=invoice.BalanceToPay__c != null ? invoice.BalanceToPay__c : 0;
                        }
                        if ((invoice.Invoice_Status__c == 'Open' || invoice.Invoice_Status__c == 'Partially Paid') && (!invoice.Invoice_Description__c?.containsIgnoreCase('DP') && !invoice.Invoice_Description__c?.containsIgnoreCase('Admin') && !invoice.Invoice_Description__c?.containsIgnoreCase('Oqood')  && !invoice.Invoice_Description__c?.containsIgnoreCase('Registration') && invoice.Invoice_Description__c != 'Installment' && invoice.Invoice_Description__c != 'Installment Invoice' )) {
                            
                            balDueCollectionOther += invoice.BalanceToPay__c != null ? invoice.BalanceToPay__c : 0;   
                        }


                        
                    }
                }
                
                if(actualInvoiceDueAdminFee!=null && actualInvoiceDueAdminFee!=0){
                    actualInvoiceAdminFee =  actualInvoiceDueAdminFee;
                }
                
                /************************/              
               system.debug('actualInvoiceAdminFee >>'+actualInvoiceAdminFee );
               system.debug('actualInvoiceDueOqoodFee >>'+actualInvoiceDueOqoodFee );
                cuOtherCharges = [ SELECT Id, Charges_Name__c, Other_Charge__c, Amount__c, Amount_IncVAT__c,Type__c, 
                                  Rate__c, VAT_Rate__c, Sales_Booking__c, Customer_Unit__c,
                                  Customer_Unit__r.Project__c, Customer_Unit__r.Project__r.Country__c,
                                  Customer_Unit__r.Project__r.Project_Currency__c,Immediate_Registration_fees__c
                                  FROM Customer_Unit_Other_Charges__c where Customer_Unit__c=:recordId];
                
                for (Customer_Unit_Other_Charges__c crg : cuOtherCharges) {
                    if ((actualInvoiceDueOqoodFee==null||actualInvoiceDueOqoodFee==0 ) && (crg.Charges_Name__c == 'Registration Fees' || crg.Charges_Name__c.containsIgnoreCase('Oqood'))) {
                        actualInvoiceDueOqoodFee = crg.Amount_IncVAT__c;
                        actualInvoiceBalOqoodFee= crg.Amount_IncVAT__c;
                       
                    }
                    if ((actualInvoiceAdminFee==null || actualInvoiceAdminFee==0) &&(crg.Charges_Name__c == 'Administration Fees' || crg.Charges_Name__c.containsIgnoreCase('Admin'))) {
                        actualInvoiceAdminFee = crg.Amount_IncVAT__c;
                        actualInvoiceDueAdminFee = crg.Amount_IncVAT__c;
                        actualInvoiceBalAdminFee = crg.Amount_IncVAT__c;
                    }
                }               
                
                /************************/

                
            }            
            
            
            //PDC Inventory:
            {
                
                for(PDC__C pdc:[select id, Inventory_cheque_status__c, Customer_Unit__r.id, Receipt__c,Receipt__r.Name,Receipt__r.Currency__c,Receipt__r.Unapplied_Amount__c,Receipt__r.Receipt_Amount_Number__c,Receipt__r.Oracle_Receipt_Status__c,Receipt__r.Mode_of_Payment__c,Receipt__r.Receipt_Date__c,Receipt__r.Receipt_Number__c,Receipt__r.Cheque__c,Receipt__r.Cheque_Date__c,Receipt__r.Receipt_Status__c,Receipt__r.Receipt_Amount_Project_Currency__c, Receipt__r.Customer_Unit__r.Name,Cheque_Type__c
                                from PDC__c where Customer_Unit__r.id=:recordId and Receipt__c != null and Inventory_cheque_status__c != 'Cancelled']){
                    recPDCMap.put(pdc.Receipt__c,pdc);
                }
                
            }
            
            //4. Receipts:
            {
                
                //New start:
                
                List<Receipt__c> ReceiptLst = [SELECT Id,Name,Currency__c,Unapplied_Amount__c,Mode_of_Payment__c, Receipt_Date__c,Receipt_Number__c,Applied_Amount_Number__c, 
                                               Cheque__c,Cheque_Date__c,Receipt_Status__c,Receipt_Amount_Number__c,Oracle_Receipt_Status__c,
                                               Receipt_Amount_Project_Currency__c, Customer_Unit__r.Name,Cheque_Type__c,GL_Date__c 
                                               FROM Receipt__c
                                               WHERE Customer_Unit__c =: recordId 
                                               AND Is_Receipt_Not_Realized__c = false 
                                               order by Receipt_Date__c
                                              ];
                
                
                if(ReceiptLst != null && !ReceiptLst.isEmpty()) {
                    for(Receipt__c receipt : ReceiptLst) {
                        
                        if(receipt.Oracle_Receipt_Status__c=='CLEARED'){
                            ReleaseReceiptWrapper releaseReceipt = new ReleaseReceiptWrapper();
                            releaseReceipt.receiptDate = receipt.Receipt_Date__c;
                            releaseReceipt.receiptNumber = receipt.Name;
                            releaseReceipt.cheque = receipt.Cheque__c;
                            releaseReceipt.chequedate = receipt.Cheque_Date__c;
                            releaseReceipt.receiptAmountNumber = receipt.Receipt_Amount_Project_Currency__c!=null?receipt.Receipt_Amount_Project_Currency__c:0;
                            releaseReceipt.receiptstatus = receipt.Receipt_Status__c;
                            if(releaseReceipt.receiptstatus == 'Not Synced')
                                releaseReceipt.receiptstatus = 'Open';
                            releaseReceipts.add(releaseReceipt);     
                            
                            totalReleaseReceiptsAmount += receipt.Receipt_Amount_Project_Currency__c;
                        }
                        
                        
                        if(receipt.Mode_of_Payment__c == 'Cheque' && receipt.Oracle_Receipt_Status__c=='REMITTED' && receipt.Cheque_Type__c == 'PDC'){
                            
                            unClearedChequeCount += releaseReceipt.size()!= null ? releaseReceipt.size() : 0;
                            
                            unrealizeCollection +=receipt.Receipt_Amount_Number__c != null? receipt.Receipt_Amount_Number__c : 0;   
                            
                        }
                        
                        if(receipt.Mode_of_Payment__c == 'Cheque' && receipt.Cheque_Type__c != null  && receipt.Oracle_Receipt_Status__c == 'BOUNCED'  ){
                            pdcChecueBouncedCount += 1;
                            pdcChecueBouncedAmount += receipt.Receipt_Amount_Number__c!=null?receipt.Receipt_Amount_Number__c:0;
                        }
                    }
                    
                }           
                
                // Override unrealizeCollection to populate the value from both fields as requested
                unrealizeCollection = (customerUnit.Un_Realized_Collection_PDCs__c != null ? customerUnit.Un_Realized_Collection_PDCs__c : 0) + (customerUnit.Un_Realized_Collection_DDS__c != null ? customerUnit.Un_Realized_Collection_DDS__c : 0);
                
                if(totalReleaseReceiptsAmount != null && unrealizeCollection != null){
                    grandtotalReceiptsAmount = totalReleaseReceiptsAmount + unrealizeCollection;
                }
                
                
                unappliedReceipt = [SELECT Id,Name,Currency__c,Unapplied_Amount__c,Receipt_Amount_Number__c,Oracle_Receipt_Status__c,Mode_of_Payment__c, Receipt_Date__c,Receipt_Number__c, 
                                    Cheque__c,Cheque_Date__c,Receipt_Status__c,
                                    Receipt_Amount_Project_Currency__c, Customer_Unit__r.Name,Cheque_Type__c,(Select id,Cheque_Type__c,Inventory_cheque_status__c from PDCs__r Where Inventory_cheque_status__c = 'Hold') 
                                    FROM Receipt__c 
                                    WHERE Unapplied_Amount__c > 0 
                                    AND Receipt_Status__c != 'Cancelled' AND Receipt_Status__c != 'Not Synced'
                                    AND Customer_Unit__c =: recordId 
                                    AND Is_Receipt_Not_Realized__c = false
                                    order by Receipt_Date__c];
                
                if(unappliedReceipt != null && !unappliedReceipt.isEmpty()) {
                    for(Receipt__c receipt : unappliedReceipt) {
                        if(receipt.Mode_of_Payment__c == 'Cheque' && receipt.Cheque_Type__c != null && receipt.Cheque_Type__c == 'PDC' && receipt.PDCs__r.size() != null ){
                            pdcChecueHeldCount += receipt.PDCs__r.size()!= null ? receipt.PDCs__r.size() : 0;
                        }
                                             
                        if(receipt.Unapplied_Amount__c != null && receipt.Oracle_Receipt_Status__c == 'CLEARED' && receipt.Unapplied_Amount__c > 0){
                            totalUnappliedAmount += receipt.Unapplied_Amount__c;
                        }
                        if(totalReleaseReceiptsAmount != null && unrealizeCollection != null){
                            grandtotalReceiptsAmount = totalReleaseReceiptsAmount + unrealizeCollection;
                        }
                        if((receipt.Cheque_Type__c == null || receipt.Cheque_Type__c == '') || (receipt.Cheque_Type__c != null && receipt.Cheque_Type__c != 'PDC')){
                            unAppliedReceiptsWrapper unAppliedReceipt = new unAppliedReceiptsWrapper();
                            unAppliedReceipt.receiptCurrency = receipt.Currency__c;
                            unAppliedReceipt.unAppliedAmount = receipt.Unapplied_Amount__c;
                            unAppliedReceipt.modeOfPayment = receipt.Mode_of_Payment__c;
                            unAppliedReceipt.receiptDate = receipt.Receipt_Date__c;
                            unAppliedReceipt.receiptNumber = receipt.Name;
                            unAppliedReceipt.cheque = receipt.Cheque__c;
                            unAppliedReceipt.chequedate = receipt.Cheque_Date__c;
                            unAppliedReceipt.receiptstatus = receipt.Receipt_Status__c;
                            if(unAppliedReceipt.receiptstatus == 'Not Synced')
                                unAppliedReceipt.receiptstatus = 'Open';
                            unAppliedReceipt.receiptAmountProjectCurrency = receipt.Receipt_Amount_Project_Currency__c;
                            unAppliedReceipt.customerUnitName = receipt.Customer_Unit__r.Name;
                            unappliedReceipts.add(unAppliedReceipt);
                        }
                        /*else if(receipt.Mode_of_Payment__c == 'Cheque' && receipt.Cheque_Type__c != null && receipt.Cheque_Type__c == 'PDC'){
                            PDCReceiptsWrapper pdcReceipt = new PDCReceiptsWrapper();
                            pdcReceipt.receiptCurrency = receipt.Currency__c;
                            pdcReceipt.unAppliedAmount = receipt.Unapplied_Amount__c;
                            pdcReceipt.modeOfPayment = receipt.Mode_of_Payment__c;
                            pdcReceipt.receiptDate = receipt.Receipt_Date__c;
                            pdcReceipt.receiptNumber = receipt.Name;
                            pdcReceipt.cheque = receipt.Cheque__c;
                            pdcReceipt.chequedate = receipt.Cheque_Date__c;
                            pdcReceipt.receiptAmountProjectCurrency = receipt.Receipt_Amount_Project_Currency__c;
                            pdcReceipt.receiptAmountNumber = receipt.Receipt_Amount_Number__c;
                            pdcReceipt.customerUnitName = receipt.Customer_Unit__r.Name;
                            
                            if(recPDCMap.get(receipt.id)!=null) {
                                pdcReceipt.receiptstatus = recPDCMap.get(receipt.id).Inventory_cheque_status__c;
                                
                                if(String.isNotBlank(pdcReceipt.receiptstatus) 
                                   && (pdcReceipt.receiptstatus == 'Submitted to Finance' || pdcReceipt.receiptstatus == 'Submitted to Cashier')) {
                                    pdcReceipt.receiptstatus = 'Collected';
                                }
                            }
                            
                            pdcReceiptsList.add(pdcReceipt);
                            
                        }*/ 
                    }
                }
                
                for(PDC__C pdc: recPDCMap.values()) {
                    PDCReceiptsWrapper pdcReceipt = new PDCReceiptsWrapper();
                    pdcReceipt.receiptCurrency = pdc.Receipt__r.Currency__c;
                    pdcReceipt.unAppliedAmount = pdc.Receipt__r.Unapplied_Amount__c;
                    pdcReceipt.modeOfPayment = pdc.Receipt__r.Mode_of_Payment__c;
                    pdcReceipt.receiptDate = pdc.Receipt__r.Receipt_Date__c;
                    pdcReceipt.receiptNumber = pdc.Receipt__r.Name;
                    pdcReceipt.cheque = pdc.Receipt__r.Cheque__c;
                    pdcReceipt.chequedate = pdc.Receipt__r.Cheque_Date__c;
                    pdcReceipt.receiptAmountProjectCurrency = pdc.Receipt__r.Receipt_Amount_Project_Currency__c;
                    pdcReceipt.receiptAmountNumber = pdc.Receipt__r.Receipt_Amount_Number__c;
                    pdcReceipt.customerUnitName = pdc.Receipt__r.Customer_Unit__r.Name;                   
                    if(recPDCMap.get(pdc.Receipt__c)!=null) {
                        pdcReceipt.receiptstatus = recPDCMap.get(pdc.Receipt__c).Inventory_cheque_status__c;                       
                        if(String.isNotBlank(pdcReceipt.receiptstatus) 
                           && (pdcReceipt.receiptstatus == 'Submitted to Finance' || pdcReceipt.receiptstatus == 'Submitted to Cashier')) {
                            pdcReceipt.receiptstatus = 'Collected';
                        }
                    }                   
                    pdcReceiptsList.add(pdcReceipt);                   
                }
                
                
                
            }
            
            
             system.debug('LPF_invId_debit_PenaltyMap>>'+LPF_invId_debit_PenaltyMap.size());
            
            //5. Payment TErms
            {
                 system.debug('LPF_invId_debit_PenaltyMap>>'+LPF_invId_debit_PenaltyMap.size());
                paymentLineItemList = [Select Id, DDS_Created__c, Due_Amount_Number__c,Balance_to_Pay__c ,Invoice_Generated__c, Final_Amount__c,Paid_Amount_Number__c,Paid_Amount__c, Installment__c, Payment_Milestone_Name__c, 
                                       Payment_Milestone_Arabic__c,Due_Days__c,Selected_Payment_Plan__r.Customer_Unit__r.Name, Percent__c, Payment_Date__c,Forecast_Payment_Date__c,Total_Amount_Incl_VAT__c, 
                                       VAT_Amount__c,Invoice_Status__c,Selected_Payment_Plan__r.Is_Furniture_Package__c,Selected_Payment_Plan__r.Furniture_Package__c,Due_Type__c,
                                       Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Anticipated_Completion_Date__c,
                                       (SELECT Id,Due_Amount__c,Adjusted_Amount__c,Invoice_Status__c,Due_Amount_Inclusive_VAT__c,Amount_Paid__c,BalanceToPay__c,Invoice_Due_Date__c,Amount_Paid_Including_Adjusted_Amount__c,Delay_Days__c FROM Invoices__r where Invoice_Category__c = 'Actual' and Cancelled__c=false AND (Invoice_Due_Date__c <= Today OR (Amount_Paid__c > 0)))
                                       FROM Payment_Line_Item__c 
                                       WHERE Selected_Payment_Plan__r.Customer_Unit__c =: recordId 
                                       AND Selected_Payment_Plan__r.Is_Active__c = TRUE 
                                       ORDER BY Payment_Date__c ASC NULLS LAST , Installment__c ASC];
                
                
                if(paymentLineItemList.size() > 0 && paymentLineItemList != null){
                     system.debug('LPF_invId_debit_PenaltyMap>>'+LPF_invId_debit_PenaltyMap.size());
                    
                    for (Payment_Line_Item__c pli : paymentLineItemList) {
                        if(pli.Selected_Payment_Plan__r.Is_Furniture_Package__c == true) {
                            if(pli.Total_Amount_Incl_VAT__c!=null) {
                                PremiumFinishTotalAmountPaymentTerm += pli.Total_Amount_Incl_VAT__c;
                            }
                            if(pli.Total_Amount_Incl_VAT__c!=null && pli.Payment_Date__c <= Today ) {
                                PremiumFinishDueAmountPaymentTerm += pli.Total_Amount_Incl_VAT__c;
                                if(pli.Paid_Amount_Number__c > 0) {
                                    PremiumFinishPaidAmountPaymentTerm += pli.Paid_Amount_Number__c;
                                }
                                if(pli.Balance_to_Pay__c>0) {
                                    PremiumFinishBalanceDuePaymentTerm += pli.Balance_to_Pay__c;
                                }
                            }
                        }
                        else {
                        paymentLineItemWrapper pliWrapper = new paymentLineItemWrapper();
                        pliWrapper.pliPaymentDate = pli.Payment_Milestone_Name__c == 'On Completion' ? pli.Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Anticipated_Completion_Date__c : pli.Payment_Date__c ;
                        pliWrapper.pliDueType = pli.Due_Type__c;
                        pliWrapper.pliMileStoneName = pli.Payment_Milestone_Name__c;
                        pliWrapper.pliDueAmountNumber = pli.Due_Amount_Number__c;
                        pliWrapper.pliVatAmount = pli.VAT_Amount__c ;
                        pliWrapper.pliDueAmountIncVat = pli.Total_Amount_Incl_VAT__c;
                        pliWrapper.ddsCreated = pli.DDS_Created__c;
                        
                        if(pli.Total_Amount_Incl_VAT__c!=null && pli.Payment_Date__c<=date.today())
                            TotalInstallmentsDue += pli.Total_Amount_Incl_VAT__c;
                        if( pli.Invoice_Generated__c=true){
                            totalDueAmount += pli.Total_Amount_Incl_VAT__c;
                        }
                       // pliWrapper.pliDueDays = 0 ;
                        for(Invoice__c inv : pli.Invoices__r){
                            system.debug('inv>>'+inv);
                            
                          if(pli.Payment_Date__c<=date.today() ){
                                if(inv.BalanceToPay__c>0){
                                    pliWrapper.pliOverDueAmount = inv.BalanceToPay__c;
                                    this.TotalInstallmentsBal += inv.BalanceToPay__c;
                                }
                                TotalInstallmentsPaid +=  inv.Amount_Paid_Including_Adjusted_Amount__c;
                            }
                           
                            pliWrapper.pliInvoiceStatus = inv.Invoice_Status__c;
                            pliWrapper.pliPaidAmountNumber = inv.Amount_Paid_Including_Adjusted_Amount__c;
                            
                            //Penalty
                            system.debug('LPF_invId_debit_PenaltyMap>>'+LPF_invId_debit_PenaltyMap.size());
                            if(LPF_invId_debit_PenaltyMap!=null && LPF_invId_debit_PenaltyMap.get(inv.id)!=null){
                                system.debug('debit LPF_invId_debit_PenaltyMap>>'+LPF_invId_debit_PenaltyMap.get(inv.id));
                                pliWrapper.pliPenalty = LPF_invId_debit_PenaltyMap.get(inv.id).Debit_Amount_Number__c;
                                pliWrapper.pliAppliedPenalty = LPF_invId_debit_PenaltyMap.get(inv.id).Applied_Amount_Number__c;
                            }
                            
                            totalPaidAmount+=  inv.Amount_Paid_Including_Adjusted_Amount__c;
                            totalAdjustedAmount += inv.Adjusted_Amount__c;
                            if(inv.BalanceToPay__c>0)
                                this.totalOverDueAmount += inv.BalanceToPay__c;
                                                   
                            pliWrapper.pliDueDays = inv.Delay_Days__c ;
                        } 
                            
                        paymentLineItems.add(pliWrapper);
                        
                    }
                    }
                    PremiumFinishTotalAmount = PremiumFinishTotalAmountPaymentTerm != null && PremiumFinishTotalAmountPaymentTerm > 0? PremiumFinishTotalAmountPaymentTerm : PremiumFinishTotalAmount;
                    PremiumFinishDueAmountOverallPT = PremiumFinishDueAmountPaymentTerm != null  && PremiumFinishDueAmountPaymentTerm > 0? PremiumFinishDueAmountPaymentTerm : PremiumFinishDueAmount;
                    PremiumFinishPaidAmountOverallPT = PremiumFinishPaidAmountPaymentTerm != null  && PremiumFinishPaidAmountPaymentTerm > 0? PremiumFinishPaidAmountPaymentTerm : PremiumFinishPaidAmount;
                    PremiumFinishBalanceDueOverallPT = PremiumFinishBalanceDuePaymentTerm != null && PremiumFinishBalanceDuePaymentTerm > 0? PremiumFinishBalanceDuePaymentTerm : PremiumFinishBalanceDue;
                }
                
                
                for (Payment_Line_Item__c lineItem : paymentLineItemList) {
                  if(lineItem .Selected_Payment_Plan__r.Is_Furniture_Package__c == false) { 
                  //  totalofInstallmentsBalToPay +=lineItem.Balance_to_Pay__c != null ? lineItem.Balance_to_Pay__c : 0;
                    totalofInstallments += lineItem.Due_Amount_Number__c != null ? lineItem.Due_Amount_Number__c : 0;
                    totalofInstallmentsIncVat += lineItem.Total_Amount_Incl_VAT__c != null ? lineItem.Total_Amount_Incl_VAT__c : 0;
                    totalVat += lineItem.VAT_Amount__c != null ? lineItem.VAT_Amount__c : 0;
                   // totalReceivedAmount += lineItem.Paid_Amount_Number__c != null ? lineItem.Paid_Amount_Number__c : 0;                  
                  }
                }
                
                
            }
            
            
            
            
            toalCollectableAmount = SellingPriceVAT +actualInvoiceDueOqoodFee  + actualInvoiceAdminFee + actualInvoiceDueOtherCharges+ PremiumFinishTotalAmount; 
            
            toalDueAmount = TotalInstallmentsDue + actualInvoiceDueOqoodFee + actualInvoiceAdminFee + actualInvoiceDueOtherCharges +PremiumFinishDueAmount ; 
            
            RealizedCollections =totalReleaseReceiptsAmount+creditMemoAmount-fundTransferamount-totalRefundAmount;
            
            //futureInstallmentsAmount = RealizedCollections -(TotalInstallmentsDue + penaltyDue)>0?RealizedCollections -(TotalInstallmentsDue + penaltyDue):0;
            //futureInstallmentsAmount = RealizedCollections -toalDueAmount > 0? RealizedCollections -toalDueAmount:0; - Venkatesh
            futureInstallmentsAmount = ((RealizedCollections + totalAdjustedAmount) - (toalDueAmount+penaltyDue)) > 0? ((RealizedCollections + totalAdjustedAmount) -(toalDueAmount+penaltyDue)) : 0;
            
            TotalCollections = RealizedCollections+unrealizeCollection+DiscountAllowed;
            PendingCollections = (((toalCollectableAmount+penaltyDue)-TotalCollections)-totalAdjustedAmount) < 0 ? 0 : ((toalCollectableAmount+penaltyDue)-TotalCollections)-totalAdjustedAmount;

            totalBalAmount = this.totalDueAmount - totalPaidAmount;

        }
    }
    
    @AuraEnabled(cacheable=true)
    public static string generateSOA(Id customerUnitId) {
        system.debug('Inside Apex generate SOA CustomerUnitId --> '+customerUnitId);
        String content;
        if (!Test.isRunningTest()) {
            content = getSOAContent(customerUnitId);
            system.debug(' content from VF--> '+content);
        } else {
            // content = 'Test class';
            content = getSOAContent(customerUnitId);
            system.debug(' content from VF--> '+content);
        }
        return content;
    }
    
    private static String getSOAContent(Id customerUnitId) {
        Blob blobData;
        system.debug('Inside getSOAContent method CustomerUnitId --> '+customerUnitId);
        PageReference pageref = new PageReference('/apex/GenerateSOASamana?id=' + customerUnitId);
        system.debug('PageRef====> '+pageref);
        if (!Test.isRunningTest()) {
            if(pageRef != null){
                system.debug('pageRef is not null');
                blobData = pageRef.getContent();
            }
        } else {
            blobData = Blob.valueOf('Test class');
        }
        return EncodingUtil.base64Encode(blobData);
    }
    
    public class PDCReceiptsWrapper{
        public String receiptCurrency{ get; set; }
        public Decimal unAppliedAmount{ get; set; }
        public String modeOfPayment{ get; set; }
        public Date receiptDate{ get; set; }
        public string receiptNumber{ get; set; }
        public string receiptstatus { get; set; }
        public Decimal receiptAmountProjectCurrency{ get; set; }
        public Decimal receiptAmountNumber{ get; set; }
        public string customerUnitName{ get; set; }
        public Date chequedate {get ; set;}
        public string cheque{get ;set;}
    }
    
    public class unAppliedReceiptsWrapper{
        public String receiptCurrency{ get; set; }
        public Decimal unAppliedAmount{ get; set; }
        public String modeOfPayment{ get; set; }
        public Date receiptDate{ get; set; }
        public string receiptNumber{ get; set; }
        public Decimal receiptAmountProjectCurrency{ get; set; }
        public string customerUnitName{ get; set; }
        public string cheque{get ;set;}
        public Date chequedate {get ; set;}
        public string receiptstatus {get ; set ; }
    }
    
    public class paymentLineItemWrapper{
        public Date pliPaymentDate{ get; set; }
        public Decimal pliDueAmountNumber{ get; set; }
        public Decimal pliVatAmount{ get; set; }
        public Decimal pliDueAmountIncVat{ get; set; }
        public Decimal pliPenalty{ get; set; }
        public Decimal pliPaidAmountNumber{ get; set; }
        public Decimal pliOverDueAmount{ get; set; }
        public string pliInvoiceStatus{ get; set; }
        public Decimal pliDueDays{get ;set;}
        public Decimal pliAppliedPenalty{get ;set;}
        public String pliDueType{get ;set;}
        public String pliMileStoneName{get ;set;}
        public Boolean ddsCreated{ get; set; }
        
    }
    
    public class creditMemoWrapper{
        public Date creditMemoDate{ get; set; }
        public String creditMemoType{ get; set; }
        public String transactionType{ get; set; }
        public Decimal creditAmountNumber{ get; set; }
        public string creditMemoSB{get;set;}
        
        
    }
    public class invoiceWrapper{
        public Date invoiceDueDate{ get; set; }
        public String invoiceName{ get; set; }
        public String description{ get; set; }
        public String transactiontype{ get; set; }
        public Decimal invoiceAmountNumber{ get; set; }
        
        
        
    }
    public class debitMemoWrapper{
        public Date debitMemoDate{ get; set; }
        public String debitMemoType{ get; set; }
        public String transactionType{ get; set; }
        public Decimal debitAmountNumber{ get; set; }
        public string debitMemoSB{get;set;}
        
        
    }
    
    public class ReleaseReceiptWrapper{
        public String receiptCurrency{ get; set; }
        public Decimal unAppliedAmount{ get; set; }
        public String modeOfPayment{ get; set; }
        public Date receiptDate{ get; set; }
        public string receiptNumber{ get; set; }
        public string receiptstatus { get; set; }
        public Decimal receiptAmountProjectCurrency{ get; set; }
        public string customerUnitName{ get; set; }
        public string cheque{get ;set;}
        public Date chequedate {get ; set;}
        public Decimal receiptAmountNumber{ get; set; }
    }
    
    public static boolean containsEnglishLetters(string name){
        Pattern regexPattern = Pattern.compile('[A-Za-z]');
        Matcher matcher = regexPattern.matcher(name);
        Boolean containsEnglishLetters = matcher.find();
        return containsEnglishLetters;
    }
}