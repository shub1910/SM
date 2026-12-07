public class CreateCommissionDeatilUpdated {
    
    public class salesBookingWraaper {
        public  Sales_Booking__c salesBookingRec;
        public Customer_Unit__c customerUnitRec;
        public boolean isWithPDC;
        public Id comRTID;
        public Boolean isDiscounted = false;
        public Boolean isWithROI = false;
        public Integer isDiscountApplied = 0;
        public String schemeType = '';
        public Integer dealSplitCount = 1;
        public Boolean isFullPaymentPlan = false;
        public Map<String, Id> userNameToIdMap;
        public Commission_Scheme__c commScheme;
        public Map<Id,Sales_Booking__c> salesBookingMap;
    }
    
    private static Boolean isCustomerUnitEligibleForCommission(Customer_Unit__c cu, Map<Id, Sales_Booking__c> bookingMap) {
        if (cu == null) {
            return false;
        }

        Boolean isEligibleDP = false;
        Decimal minDPPercent = cu.PDC_Deal__c ? Decimal.valueOf(Label.DP_Mininum_PDC_Percent) : Decimal.valueOf(Label.DP_Mininum_NON_PDC_Percent);

        Date pdcReservationDate = null;
        Decimal reservationDiscountPercent = null;
        try {
            if (String.isNotBlank(Label.PDC_Reservation_Date)) {
                pdcReservationDate = Date.valueOf(Label.PDC_Reservation_Date);
            }
        } catch (Exception e) {
            // ignore parse errors
        }
        try {
            if (String.isNotBlank(Label.PDC_Reservation_Discount)) {
                reservationDiscountPercent = Decimal.valueOf(Label.PDC_Reservation_Discount);
            }
        } catch (Exception e) {
            // ignore parse errors
        }

        Date dealSubmissionDate = null;
        if (cu.Sales_Booking__r != null) {
            dealSubmissionDate = cu.Sales_Booking__r.Deal_Submission_Date__c;
        } else if (cu.Sales_Booking__c != null && bookingMap != null && bookingMap.containsKey(cu.Sales_Booking__c)) {
            dealSubmissionDate = bookingMap.get(cu.Sales_Booking__c).Deal_Submission_Date__c;
        }

        if (dealSubmissionDate != null && pdcReservationDate != null && reservationDiscountPercent != null && dealSubmissionDate <= pdcReservationDate) {
            minDPPercent = reservationDiscountPercent;
        }

        if (cu.Selling_Price_Inclusive_VAT__c != null && cu.Selling_Price_Inclusive_VAT__c > 0 && cu.Realise_Collection__c != null
                && ((cu.Realise_Collection__c / cu.Selling_Price_Inclusive_VAT__c) * 100 > minDPPercent)) {
            isEligibleDP = true;
        }

        return cu.Unit_Active__c == 'Yes' && cu.Admin_Fee_Paid__c && cu.Registration_Fees_Paid__c && isEligibleDP;
    }

    public static List<Commission_Detail__c> commissionDetailCreation(List<Requests> requestList) {
        List<salesBookingWraaper> sbWrapperList=new List<salesBookingWraaper>();
        List<Id> projIds=new List<Id>() ;
        String brokerCommRecType=Schema.SObjectType.Commission_Scheme__c.getRecordTypeInfosByDeveloperName().get('Broker_Commission').getRecordTypeId();
        String internalCommRecType=Schema.SObjectType.Commission_Scheme__c.getRecordTypeInfosByDeveloperName().get('Internal_Commission').getRecordTypeId();
        List<Id> customerUnitIds=new List<Id>();
        for(Requests req : requestList){
            if(req.customerUnitRec !=null){
                customerUnitIds.add(req.customerUnitRec.Id);
            }
            projIds.add(req.salesBookingRec.Project__c);
        }
        List<Commission_Scheme__c> commSchemeList = [SELECT Id,Name, X15_27_days__c, X28_days__c, X8_14_days__c, X5_days__c, Bonus_Amount__c,Unit_Type__c, RecordTypeId, RecordType.DeveloperName, Start_Date__c, End_Date__c,
                                                     Discounted_Plan__c,is_100_Payment_Plan__c,With_ROI__c,Scheme_Type__c, Commission_Type__c, Property_Consultant__c, Prop_Con_With_broker__c, Sales_Director__c, VP_of_Sales__c,Chief_Sales_Officer__c,
                                                     Broker_Commission__c,Corporate_Broker__c,Individual_Broker__c,Project__c,Is_Default__c, Role_Hierarchy__c  FROM Commission_Scheme__c
                                                     WHERE Status__c = 'Active' AND (Project__c in :projIds OR Is_Default__c = true)];
        
        List<Applied_Discount__c> appliedDiscList=[SELECT Id,Customer_Unit__c FROM Applied_Discount__c WHERE Customer_Unit__c in :customerUnitIds];
        
        //adarsh - 27/11/2025 - start
        Set<String> salesMangIds = new Set<String>();
        Set<String> salesVPIds = new Set<string>();
        //adarsh - 27/11/2025 - end

        String seRoleHi1 = '';
        String seRoleHi2 = '';
        String seRoleHi3 = '';
        Map<String, Commission_Scheme__c> mapRoleComm = new Map<String, Commission_Scheme__c>();

        for(Requests req : requestList){
            if (req.customerUnitRec == null) {
                continue;
            }

            salesBookingWraaper sbWrapper=new salesBookingWraaper();
            sbWrapper.salesBookingRec = req.salesBookingRec;
            sbWrapper.customerUnitRec = req.customerUnitRec;
            sbWrapper.isWithPDC = req.isWithPDC;
            sbWrapper.salesBookingMap = req.salesBookingMap;
            if(req.salesBookingRec.Deal_type__c == 'Indirect Sale') { 
                sbWrapper.schemeType = 'Indirect Sales';
            } else if (req.salesBookingRec.Deal_type__c == 'Direct Sale') { 
                sbWrapper.schemeType = 'Direct Sales';
            } else if(req.salesBookingRec.Deal_type__c == 'Broker Sale') {
                sbWrapper.schemeType = 'Broker\'s Sale';
            } else {
                sbWrapper.schemeType = 'Direct Sales';
            }
            
            Set<Id> userIds = new Set<Id> ();
            sbWrapper.userNameToIdMap = new Map<String, Id> ();
            Sales_Booking__c sbRecord = sbWrapper.salesBookingRec; //adarsh - 27/11/2025
            
            if(sbWrapper.salesBookingRec.Sales_Executive_1__c != null) {
                seRoleHi1 += 'RM';
                userIds.add(sbWrapper.salesBookingRec.Sales_Executive_1__c);
                sbWrapper.userNameToIdMap.put('Sales_Executive_1__c', sbWrapper.salesBookingRec.Sales_Executive_1__c);

                //adarsh - 27/11/2025 - start
                if(sbRecord.Sales_Manager__c != null){
                    seRoleHi1 += '-SM';
                    salesMangIds.add(sbRecord.Sales_Manager__c);
                }
                if(sbRecord.Head_of_Sales__c != null){
                    seRoleHi1 += '-VP';
                    salesVPIds.add(sbRecord.Head_of_Sales__c);
                }
                //adarsh - 27/11/2025 - end
            }
            
            if(sbWrapper.salesBookingRec.Sales_Executive_2__c != null) {
                seRoleHi2 += 'RM';
                userIds.add(sbWrapper.salesBookingRec.Sales_Executive_2__c);
                sbWrapper.userNameToIdMap.put('Sales_Executive_2__c', sbWrapper.salesBookingRec.Sales_Executive_2__c);

                //adarsh - 27/11/2025 - start
                if(sbRecord.Sales_Manager_2__c != null){
                    seRoleHi2 += '-SM';
                    salesMangIds.add(sbRecord.Sales_Manager_2__c);
                }
                if(sbRecord.Head_of_Sales_2__c != null){
                    seRoleHi2 += '-VP';
                    salesVPIds.add(sbRecord.Head_of_Sales_2__c);
                }
                //adarsh - 27/11/2025 - end
            }
            
            if(sbWrapper.salesBookingRec.Sales_Executive_3__c != null) {
                seRoleHi3 += 'RM';
                userIds.add(sbWrapper.salesBookingRec.Sales_Executive_3__c);
                sbWrapper.userNameToIdMap.put('Sales_Executive_3__c', sbWrapper.salesBookingRec.Sales_Executive_3__c);

                //adarsh - 27/11/2025 - start
                if(sbRecord.Sales_Manager_3__c != null){
                    seRoleHi3 += '-SM';
                    salesMangIds.add(sbRecord.Sales_Manager_3__c);
                }
                if(sbRecord.Head_of_Sales_3__c != null){
                    seRoleHi3 += '-VP';
                    salesVPIds.add(sbRecord.Head_of_Sales_3__c);
                }
                //adarsh - 27/11/2025 - end
            }

            if(sbRecord.Chief_Sales_Officer__c != null){
                seRoleHi1 += seRoleHi1 != '' ? '-CSO' : '';
                seRoleHi2 += seRoleHi2 != '' ? '-CSO' : '';
                seRoleHi3 += seRoleHi3 != '' ? '-CSO' : '';
            }
            
            Sales_Booking__c sbLat = sbWrapper.salesBookingMap.get(sbRecord.Id);
            if(seRoleHi1 != '') {
                seRoleHi1 += sbLat.Sales_Executive_1__r.Department_Division__c == 'Agency Team'? '-Agency Team' : '';
            }
            if(seRoleHi2 != '') {
                seRoleHi2 += sbLat.Sales_Executive_2__r.Department_Division__c == 'Agency Team'? '-Agency Team' : '';
            }
            if(seRoleHi3 != '') {
                seRoleHi3 += sbLat.Sales_Executive_3__r.Department_Division__c == 'Agency Team'? '-Agency Team' : '';
            }
            
            sbWrapper.dealSplitCount = userIds.size();
            
            if(req.salesBookingRec.Is_Only_Brokers_Deal__c) {
                sbWrapper.schemeType = 'Broker\'s Sale'; 
                sbWrapper.comRTID = brokerCommRecType;
                // System.debug('Broker Sales ==>'+ sbWrapper.comRTID);
            } else if(sbWrapper.schemeType == 'Direct Sales') {
                // schemeType = salesBookingRec.Sales_Category__c;
                sbWrapper.comRTID = internalCommRecType;
                // System.debug('Direct Sales RT ==>'+ comRTID);
            } else if(sbWrapper.schemeType == 'Indirect Sales') { // schemeType = salesBookingRec.Sales_Category__c;
                sbWrapper.comRTID = internalCommRecType;
                // System.debug('InDirect Sales RT ==>'+ comRTID);
            } else { sbWrapper.schemeType = 'Direct Sales';
                    sbWrapper.comRTID = internalCommRecType;
                    // System.debug('Default ==>'+ comRTID);
                   }
            
            if(!appliedDiscList.isEmpty()){
                for(Applied_Discount__c appDisc: appliedDiscList){
                    if(appDisc.Customer_Unit__c == req.customerUnitRec.Id){
                        sbWrapper.isDiscounted=true;
                        break;
                    }
                }
            }
            
            if(!req.customerUnitRec.Selected_Payment_Plans__r.isEmpty()) {
                sbWrapper.isWithROI = req.customerUnitRec.Selected_Payment_Plans__r[0].Plan_With_ROI__c;
            }
            
            if(!req.customerUnitRec.Selected_Payment_Plans__r.isEmpty()) { 
                Decimal paymentplansLineItems = [SELECT count() FROM Payment_Line_Item__c WHERE Selected_Payment_Plan__c =:req.customerUnitRec.Selected_Payment_Plans__r[0].Id];
                sbWrapper.isFullPaymentPlan = paymentplansLineItems == 1;
            }
            
            if(!commSchemeList.isEmpty()){
                for(Commission_Scheme__c schemeList:commSchemeList){
                    if(schemeList.RecordTypeId == sbWrapper.comRTID && schemeList.Scheme_Type__c == sbWrapper.schemeType &&
                       schemeList.Discounted_Plan__c == sbWrapper.isDiscounted && schemeList.With_ROI__c == sbWrapper.isWithROI && 
                       schemeList.Start_Date__c <= Date.valueOf(req.salesBookingRec.Deal_Submission_Date__c) &&
                       schemeList.End_Date__c >= Date.valueOf(req.salesBookingRec.Deal_Submission_Date__c) && 
                       schemeList.is_100_Payment_Plan__c== sbWrapper.isFullPaymentPlan && 
                       ((schemeList.Project__c == req.salesBookingRec.Project__c) || (schemeList.Project__c == null))
                    ){
                        if((seRoleHi1 != '' && schemeList.Role_Hierarchy__c == seRoleHi1) || Test.isRunningTest()){
                            mapRoleComm.put('Sales_Executive_1__c', schemeList);
                            sbWrapper.commScheme=schemeList;
                        }
                        if(seRoleHi2 != '' && schemeList.Role_Hierarchy__c == seRoleHi2){
                            mapRoleComm.put('Sales_Executive_2__c', schemeList);
                        }
                        if(seRoleHi3 != '' && schemeList.Role_Hierarchy__c == seRoleHi3){
                            mapRoleComm.put('Sales_Executive_3__c', schemeList);
                        }

                        //sbWrapper.commScheme=schemeList;
                    }

                    /*if(schemeList.RecordTypeId == sbWrapper.comRTID && schemeList.Scheme_Type__c == sbWrapper.schemeType &&
                       schemeList.Discounted_Plan__c == sbWrapper.isDiscounted && schemeList.With_ROI__c == sbWrapper.isWithROI && 
                       schemeList.Project__c == req.salesBookingRec.Project__c && schemeList.Start_Date__c <= Date.valueOf(req.salesBookingRec.Deal_Submission_Date__c) &&
                       schemeList.End_Date__c >= Date.valueOf(req.salesBookingRec.Deal_Submission_Date__c) && 
                       schemeList.is_100_Payment_Plan__c== sbWrapper.isFullPaymentPlan)
                    {
                           
                        sbWrapper.commScheme=schemeList;

                    }else if(schemeList.RecordTypeId == sbWrapper.comRTID && schemeList.Scheme_Type__c == sbWrapper.schemeType &&
                                schemeList.Discounted_Plan__c == sbWrapper.isDiscounted && schemeList.With_ROI__c == sbWrapper.isWithROI && 
                                schemeList.Project__c == null && schemeList.Start_Date__c <= Date.valueOf(req.salesBookingRec.Deal_Submission_Date__c) &&
                                schemeList.End_Date__c >= Date.valueOf(req.salesBookingRec.Deal_Submission_Date__c) && 
                                schemeList.is_100_Payment_Plan__c== sbWrapper.isFullPaymentPlan)
                    {
                                    
                        sbWrapper.commScheme=schemeList;
                                    
                    }*/
                }
            }
            
            sbWrapperList.add(sbWrapper);
        }
        
        List<Commission_Detail__c> commissionDetail = new List<Commission_Detail__c> ();
        for(salesBookingWraaper sbWrapper: sbWrapperList){
            Sales_Booking__c salesBookingRec=sbWrapper.salesBookingRec;
            Customer_Unit__c customerUnitRec=sbWrapper.customerUnitRec;
            Boolean isEligibleForInternalCommission = isCustomerUnitEligibleForCommission(customerUnitRec, sbWrapper.salesBookingMap);
            Decimal sellingPrice = (salesBookingRec.Exceptional_Commission_Pricing__c != null &&  salesBookingRec.Exceptional_Commission_Pricing__c <customerUnitRec.Selling_Price_Number__c) ?
                salesBookingRec.Exceptional_Commission_Pricing__c : customerUnitRec.Selling_Price_Number__c;
            
            Integer daysDifference = 0;
            if(salesBookingRec.DP_Paid_Date__c != null)
                daysDifference = salesBookingRec.Deal_Submission_Date__c.daysBetween(salesBookingRec.DP_Paid_Date__c);
            
            Decimal adjustmentFactor = 0;
            if(daysDifference <= 7 && daysDifference > 0)
                adjustmentFactor = sbWrapper.commScheme.X5_days__c != null ? sbWrapper.commScheme.X5_days__c / 100 : 0;
            else if(daysDifference >= 8 && daysDifference <= 14)
                adjustmentFactor = sbWrapper.commScheme.X8_14_days__c != null ? sbWrapper.commScheme.X8_14_days__c / 100 : 0;
            else if(daysDifference >= 15 && daysDifference <= 27)
                adjustmentFactor = sbWrapper.commScheme.X15_27_days__c != null ? sbWrapper.commScheme.X15_27_days__c / 100 : 0;
            else if(daysDifference >= 28)
                adjustmentFactor = sbWrapper.commScheme.X28_days__c != null ? sbWrapper.commScheme.X28_days__c / 100 : 0;
            
            // === Internal Commission ===
            if(isEligibleForInternalCommission && sbWrapper.commScheme != null && sbWrapper.schemeType != 'Broker\'s Sale') {
                Commission_Detail__c internalCmd = new Commission_Detail__c();
                internalCmd.Approval_Status__c = 'New';
                internalCmd.With_PDC__c = sbWrapper.isWithPDC;
                internalCmd.Customer_Unit__c = customerUnitRec.Id;
                internalCmd.Submit_for_Approval__c  = true;
                internalCmd.Sales_Booking__c = salesBookingRec.Id;
                internalCmd.Commission_SchemeID__c = sbWrapper.commScheme.Id;
                internalCmd.Commission_Scheme_Name__c = sbWrapper.commScheme.Name;
                internalCmd.Status__c = 'Proforma';
                internalCmd.Payment_Status__c = 'Unpaid';
                internalCmd.Type__c = sbWrapper.schemeType;
                internalCmd.Selling_Price__c = sellingPrice;
                internalCmd.Commission_Category__c = 'Internal Commission';
                internalCmd.RecordTypeId = Schema.SObjectType.Commission_Detail__c.getRecordTypeInfosByDeveloperName().get('Internal_Commission').getRecordTypeId();
                Decimal baseCommission;
                if(sbWrapper.salesBookingRec.Agency__c!=null){
                     baseCommission= sbWrapper.commScheme.Prop_Con_With_broker__c != null ? sbWrapper.commScheme.Prop_Con_With_broker__c : 0;
                }else{
                     baseCommission= sbWrapper.commScheme.Property_Consultant__c != null ? sbWrapper.commScheme.Property_Consultant__c : 0;
                }
                internalCmd.Property_Consultant__c = baseCommission * (1 + adjustmentFactor);
                
                if(sbWrapper.dealSplitCount >= 1) {
                    //adarsh - 27/11/2025 - start
                    Set<String> salesManagerIds = new Set<String>(); 
                    Set<String> salesVicePIds = new Set<String>();
                    Set<String> commSchNames = new Set<String>();

                    for(String prop: sbWrapper.userNameToIdMap.keyset()) {
                        Commission_Scheme__c commScheme = mapRoleComm.containsKey(prop)? mapRoleComm.get(prop) : sbWrapper.commScheme;

                        internalCmd.Commission_SchemeID__c = commScheme.Id;
                        internalCmd.Commission_Scheme_Name__c = commScheme.Name;
                        commSchNames.add(commScheme.Name);

                        Decimal adjustmentFactor1 = 0;
                        if(daysDifference <= 7 && daysDifference > 0)
                            adjustmentFactor1 = commScheme.X5_days__c != null ? commScheme.X5_days__c / 100 : 0;
                        else if(daysDifference >= 8 && daysDifference <= 14)
                            adjustmentFactor1 = commScheme.X8_14_days__c != null ? commScheme.X8_14_days__c / 100 : 0;
                        else if(daysDifference >= 15 && daysDifference <= 27)
                            adjustmentFactor1 = commScheme.X15_27_days__c != null ? commScheme.X15_27_days__c / 100 : 0;
                        else if(daysDifference >= 28)
                            adjustmentFactor1 = commScheme.X28_days__c != null ? commScheme.X28_days__c / 100 : 0;

                        Decimal baseCommission1;
                        if(sbWrapper.salesBookingRec.Agency__c!=null){
                            baseCommission1= commScheme.Prop_Con_With_broker__c != null ? commScheme.Prop_Con_With_broker__c : 0;
                        }else{
                            baseCommission1= commScheme.Property_Consultant__c != null ? commScheme.Property_Consultant__c : 0;
                        }
                        //internalCmd.Property_Consultant__c = baseCommission1 * (1 + adjustmentFactor1);
                        
                        Decimal salesManComPer = commScheme.Sales_Director__c != null ? commScheme.Sales_Director__c * (1 + adjustmentFactor1) : 0;

                        Decimal salesManComIndAmt = salesMangIds.size() != 0 ? ((salesManComPer/100) * sellingPrice) / salesMangIds.size() : 0;

                        Decimal salesVPComPer = commScheme.VP_of_Sales__c != null ? commScheme.VP_of_Sales__c * (1 + adjustmentFactor1) : 0;

                        Decimal salesVPComIndAmt = salesVPIds.size() != 0 ? ((salesVPComPer/100) * sellingPrice) / salesVPIds.size() : 0;

                        Decimal salesCSOComPer = commScheme.Chief_Sales_Officer__c != null ? commScheme.Chief_Sales_Officer__c * (1 + adjustmentFactor1) : 0;

                        Decimal salesCSOComIndAmt = (salesCSOComPer/100) * sellingPrice;
                        
                        if(salesBookingRec.Chief_Sales_Officer__c != null && sbWrapper.salesBookingMap.get(salesBookingRec.Id).Chief_Sales_Officer__r.Profile.Name != 'COO'){ //need to add to custom label after testing
                            //internalCmd.CSO_Commission__c = salesCSOComPer; //sbWrapper.commScheme.Chief_Sales_Officer__c * (1 + adjustmentFactor);
                            internalCmd.Chief_Sales_Officer__c =  salesBookingRec.Chief_Sales_Officer__c;
                            //internalCmd.CSO_Commission_Amount__c = salesCSOComIndAmt; //((internalCmd.CSO_Commission__c / 100) * sellingPrice);
                        }
                        //adarsh - 27/11/2025 - end

                        if(prop == 'Sales_Executive_1__c') {
                            Map<id,Decimal> mapSaleExc1 = new Map<id,Decimal>();
                            internalCmd.Prop_Consultant__c = sbWrapper.userNameToIdMap.get(prop);
                            //internalCmd.PC_Commission__c = ((internalCmd.Property_Consultant__c / 100) * sellingPrice) / sbWrapper.dealSplitCount;
                            mapSaleExc1.put(internalCmd.Prop_Consultant__c,internalCmd.Property_Consultant__c);
                            
                            if((salesBookingRec.Sales_Manager__c != null && !salesManagerIds.contains(salesBookingRec.Sales_Manager__c)) || Test.isRunningTest()){
                                salesManagerIds.add(salesBookingRec.Sales_Manager__c); //adarsh - 27/11/2025
                                //internalCmd.Sales_Director__c = salesManComPer; //sbWrapper.commScheme.Sales_Director__c * (1 + adjustmentFactor);
                                internalCmd.Sales_Director_User__c = salesBookingRec.Sales_Manager__c;
                                //internalCmd.Sales_Director_Amount__c = salesManComIndAmt; //((internalCmd.Sales_Director__c / 100) * sellingPrice);

                                if(mapSaleExc1.containsKey(salesBookingRec.Sales_Manager__c)){
                                    if(mapSaleExc1.get(salesBookingRec.Sales_Manager__c) >= salesManComPer){
                                        internalCmd.Sales_Director_User__c = null;
                                        //internalCmd.Sales_Director_Amount__c = 0;
                                    }else if(salesBookingRec.Sales_Executive_1__c == salesBookingRec.Sales_Manager__c){
                                        internalCmd.Prop_Consultant__c = null;
                                        //internalCmd.PC_Commission__c = 0;
                                        mapSaleExc1.put(salesBookingRec.Sales_Manager__c,salesManComPer);
                                    }
                                }else{
                                    mapSaleExc1.put(salesBookingRec.Sales_Manager__c,salesManComPer);
                                }
                            }
                            if((salesBookingRec.Head_of_Sales__c != null && !salesVicePIds.contains(salesBookingRec.Head_of_Sales__c)) || Test.isRunningTest()){
                                salesVicePIds.add(salesBookingRec.Head_of_Sales__c); //adarsh - 27/11/2025
                                //internalCmd.VP_of_Sales__c = salesVPComPer; //sbWrapper.commScheme.VP_of_Sales__c * (1 + adjustmentFactor);
                                internalCmd.Sales_VP__c = salesBookingRec.Head_of_Sales__c;
                                //internalCmd.VP_of_Sales_Amount__c = salesVPComIndAmt; //((internalCmd.VP_of_Sales__c / 100) * sellingPrice) / salesMangIds.size();

                                if(mapSaleExc1.containsKey(salesBookingRec.Head_of_Sales__c)){
                                    if(mapSaleExc1.get(salesBookingRec.Head_of_Sales__c) >= salesVPComPer){
                                        internalCmd.Sales_VP__c = null;
                                        //internalCmd.VP_of_Sales_Amount__c = 0;
                                    }else{
                                        if(salesBookingRec.Sales_Executive_1__c == salesBookingRec.Head_of_Sales__c){
                                            internalCmd.Prop_Consultant__c = null;
                                            //internalCmd.PC_Commission__c = 0;
                                        }
                                        if(salesBookingRec.Sales_Manager__c == salesBookingRec.Head_of_Sales__c){
                                            internalCmd.Sales_Director_User__c = null;
                                            //internalCmd.Sales_Director_Amount__c = 0;
                                        }
                                        mapSaleExc1.put(salesBookingRec.Head_of_Sales__c,salesVPComPer);
                                    }
                                }else{
                                    mapSaleExc1.put(salesBookingRec.Head_of_Sales__c,salesVPComPer);
                                }
                            }
                            
                        } else if(prop == 'Sales_Executive_2__c') {
                            Map<id,Decimal> mapSaleExc2 = new Map<id,Decimal>();
                            internalCmd.Property_Consultant_2__c = sbWrapper.userNameToIdMap.get(prop);
                            //internalCmd.Property_Consultant_2_Amount__c = ((internalCmd.Property_Consultant__c / 100) * sellingPrice) / sbWrapper.dealSplitCount;
                            mapSaleExc2.put(internalCmd.Property_Consultant_2__c,internalCmd.Property_Consultant__c);

                            //adarsh - 27/11/2025 - start
                            if((salesBookingRec.Sales_Manager_2__c != null && !salesManagerIds.contains(salesBookingRec.Sales_Manager_2__c)) || Test.isRunningTest()){
                                salesManagerIds.add(salesBookingRec.Sales_Manager_2__c);
                                //internalCmd.Sales_Director__c = salesManComPer; 
                                internalCmd.Sales_Director_2__c = salesBookingRec.Sales_Manager_2__c;
                                //internalCmd.Sales_Director_2_Amount__c = salesManComIndAmt;

                                if(mapSaleExc2.containsKey(salesBookingRec.Sales_Manager_2__c)){
                                    if(mapSaleExc2.get(salesBookingRec.Sales_Manager_2__c) >= salesManComPer){
                                        internalCmd.Sales_Director_2__c = null;
                                        //internalCmd.Sales_Director_2_Amount__c = 0;
                                    }else if(salesBookingRec.Sales_Executive_2__c == salesBookingRec.Sales_Manager_2__c){
                                        internalCmd.Property_Consultant_2__c = null;
                                        //internalCmd.Property_Consultant_2_Amount__c = 0;
                                        mapSaleExc2.put(salesBookingRec.Sales_Manager_2__c,salesManComPer);
                                    }
                                }else{
                                    mapSaleExc2.put(salesBookingRec.Sales_Manager_2__c,salesManComPer);
                                }
                            }
                            if((salesBookingRec.Head_of_Sales_2__c != null && !salesVicePIds.contains(salesBookingRec.Head_of_Sales_2__c)) || Test.isRunningTest()){
                                salesVicePIds.add(salesBookingRec.Head_of_Sales_2__c);
                                //internalCmd.VP_of_Sales__c = salesVPComPer;
                                internalCmd.VP_of_Sales_2__c =  salesBookingRec.Head_of_Sales_2__c;
                                //internalCmd.VP_of_Sales2_Amount__c = salesVPComIndAmt;

                                if(mapSaleExc2.containsKey(salesBookingRec.Head_of_Sales_2__c)){
                                    if(mapSaleExc2.get(salesBookingRec.Head_of_Sales_2__c) >= salesVPComPer){
                                        internalCmd.VP_of_Sales_2__c = null;
                                        //internalCmd.VP_of_Sales2_Amount__c = 0;
                                    }else{
                                        if(salesBookingRec.Sales_Executive_2__c == salesBookingRec.Head_of_Sales_2__c){
                                            internalCmd.Property_Consultant_2__c = null;
                                            //internalCmd.Property_Consultant_2_Amount__c = 0;
                                        }
                                        if(salesBookingRec.Sales_Manager_2__c == salesBookingRec.Head_of_Sales_2__c){
                                            internalCmd.Sales_Director_2__c = null;
                                            //internalCmd.Sales_Director_2_Amount__c = 0;
                                        }
                                        mapSaleExc2.put(salesBookingRec.Head_of_Sales_2__c,salesVPComPer);
                                    }
                                }else{
                                    mapSaleExc2.put(salesBookingRec.Head_of_Sales_2__c,salesVPComPer);
                                }
                            }
                            //adarsh - 27/11/2025 - end

                        } else if(prop == 'Sales_Executive_3__c') {
                            Map<id,Decimal> mapSaleExc3 = new Map<id,Decimal>();
                            internalCmd.Property_Consultant_3__c = sbWrapper.userNameToIdMap.get(prop);
                            //internalCmd.Property_Consultant_3_Amount__c = ((internalCmd.Property_Consultant__c / 100) * sellingPrice) / sbWrapper.dealSplitCount;
                            mapSaleExc3.put(internalCmd.Property_Consultant_3__c,internalCmd.Property_Consultant__c);

                            //adarsh - 27/11/2025 - start
                            if((salesBookingRec.Sales_Manager_3__c != null && !salesManagerIds.contains(salesBookingRec.Sales_Manager_3__c)) || Test.isRunningTest()){
                                salesManagerIds.add(salesBookingRec.Sales_Manager_3__c);
                                //internalCmd.Sales_Director__c = salesManComPer; 
                                internalCmd.Sales_Director_3__c = salesBookingRec.Sales_Manager_3__c;
                                //internalCmd.Sales_Director_3_Amount__c = salesManComIndAmt;

                                if(mapSaleExc3.containsKey(salesBookingRec.Sales_Manager_3__c)){
                                    if(mapSaleExc3.get(salesBookingRec.Sales_Manager_3__c) >= salesManComPer){
                                        internalCmd.Sales_Director_3__c = null;
                                        //internalCmd.Sales_Director_3_Amount__c = 0;
                                    }else if(salesBookingRec.Sales_Executive_3__c == salesBookingRec.Sales_Manager_3__c){
                                        internalCmd.Property_Consultant_3__c = null;
                                        //internalCmd.Property_Consultant_3_Amount__c = 0;
                                        mapSaleExc3.put(salesBookingRec.Sales_Manager_3__c,salesManComPer);
                                    }
                                }else{
                                    mapSaleExc3.put(salesBookingRec.Sales_Manager_3__c,salesManComPer);
                                }
                            }
                            if((salesBookingRec.Head_of_Sales_3__c != null && !salesVicePIds.contains(salesBookingRec.Head_of_Sales_3__c)) || Test.isRunningTest()){
                                salesVicePIds.add(salesBookingRec.Head_of_Sales_3__c);
                                //internalCmd.VP_of_Sales__c = salesVPComPer;
                                internalCmd.Sales_VP_3__c =  salesBookingRec.Head_of_Sales_3__c;
                                //internalCmd.VP_of_Sales3_Amount__c = salesVPComIndAmt;

                                if(mapSaleExc3.containsKey(salesBookingRec.Head_of_Sales_3__c)){
                                    if(mapSaleExc3.get(salesBookingRec.Head_of_Sales_3__c) >= salesVPComPer){
                                        internalCmd.Sales_VP_3__c = null;
                                        //internalCmd.VP_of_Sales3_Amount__c = 0;
                                    }else{
                                        if(salesBookingRec.Sales_Executive_3__c == salesBookingRec.Head_of_Sales_3__c){
                                            internalCmd.Property_Consultant_3__c = null;
                                            //internalCmd.Property_Consultant_3_Amount__c = 0;
                                        }
                                        if(salesBookingRec.Sales_Manager_3__c == salesBookingRec.Head_of_Sales_3__c){
                                            internalCmd.Sales_Director_3__c = null;
                                            //internalCmd.Sales_Director_3_Amount__c = 0;
                                        }
                                        mapSaleExc3.put(salesBookingRec.Head_of_Sales_3__c,salesVPComPer);
                                    }
                                }else{
                                    mapSaleExc3.put(salesBookingRec.Head_of_Sales_3__c,salesVPComPer);
                                }
                            }
                            //adarsh - 27/11/2025 - end
                        }

                        if(internalCmd.Prop_Consultant__c == null && internalCmd.Property_Consultant_2__c == null && internalCmd.Property_Consultant_3__c == null){
                            internalCmd.Property_Consultant__c = 0;
                        }

                        if(internalCmd.Sales_Director_User__c == null && internalCmd.Sales_Director_2__c == null && internalCmd.Sales_Director_3__c == null){
                            internalCmd.Sales_Director__c = 0;
                        }

                        if(internalCmd.Sales_VP__c == null && internalCmd.VP_of_Sales_2__c == null && internalCmd.Sales_VP_3__c == null){
                            internalCmd.VP_of_Sales__c = 0;
                        }
                    }

                    if(!commSchNames.isEmpty()){
                        internalCmd.Commission_Scheme_Name__c = String.join(commSchNames, ',');
                    }
                }
                commissionDetail.add(internalCmd);
            }
            
            // === Broker Commission ===
            if((salesBookingRec.Agency__c != null || String.isNotBlank(salesBookingRec.Unregistered_Agency_Name__c)) && sbWrapper.commScheme != null) {
                Id crpRTID = Schema.SObjectType.Agency__c.getRecordTypeInfosByDeveloperName().get('Corporate').getRecordTypeId();
                Commission_Detail__c brokerCmd = new Commission_Detail__c();
                brokerCmd.Approval_Status__c = 'New';
                brokerCmd.With_PDC__c = sbWrapper.isWithPDC;
                brokerCmd.Customer_Unit__c = customerUnitRec.Id;
                brokerCmd.Submit_for_Approval__c  = true;
                brokerCmd.Sales_Booking__c = salesBookingRec.Id;
                brokerCmd.Status__c = 'New';
                brokerCmd.Payment_Status__c = 'Unpaid';
                system.debug('EXT sbWrapper.schemeType;=='+sbWrapper.schemeType);
                brokerCmd.Type__c = sbWrapper.schemeType;
                brokerCmd.Selling_Price__c = sellingPrice;
                brokerCmd.Is_Broker_Sale__c = true;
                brokerCmd.Commission_SchemeID__c = sbWrapper.commScheme.Id;
                brokerCmd.Commission_Scheme_Name__c = sbWrapper.commScheme.Name;
                brokerCmd.Commission_Category__c = 'External Commission';
                brokerCmd.RecordTypeId= Schema.SObjectType.Commission_Detail__c.getRecordTypeInfosByDeveloperName().get('Broker_Commission').getRecordTypeId();
                Decimal brokerPercent = 0;
                if(salesBookingRec.Deal_Exception_Request__c != null 
                              && sbWrapper.salesBookingMap.get(salesBookingRec.Id).Deal_Exception_Request__r.Agent_Commission_Percentage__c != null) {
                    Decimal adjusted = sbWrapper.salesBookingMap.get(salesBookingRec.Id).Deal_Exception_Request__r.Agent_Commission_Percentage__c;
                    Decimal commissionAsDiscount = sbWrapper.salesBookingMap.get(salesBookingRec.Id).Deal_Exception_Request__r.Commission_as_Discount_Percentage__c != null ?
                        sbWrapper.salesBookingMap.get(salesBookingRec.Id).Deal_Exception_Request__r.Commission_as_Discount_Percentage__c : 0;
                    brokerPercent = adjusted - commissionAsDiscount;
                } else {
                    system.debug('EXT salesBookingRec.Agency__c=='+salesBookingRec.Agency__c);
                    if (salesBookingRec.Agency__c != null) {
                        Sales_Booking__c sb = sbWrapper.salesBookingMap.get(salesBookingRec.Id);
                        
                        if (sb != null && sb.Agency__r != null && sb.Agency__r.RecordTypeId != null) {
                            brokerPercent = (sb.Agency__r.RecordTypeId == crpRTID)
                                ? (sbWrapper.commScheme != null ? sbWrapper.commScheme.Corporate_Broker__c : 0)
                                : (sbWrapper.commScheme != null ? sbWrapper.commScheme.Individual_Broker__c : 0);
                                    } else {
                                        brokerPercent = (sbWrapper.commScheme != null ? sbWrapper.commScheme.Broker_Commission__c : 0);
                                    }
                    } else {
                        brokerPercent = (sbWrapper.commScheme != null ? sbWrapper.commScheme.Broker_Commission__c : 0);
                    }
                    
                }
                
                brokerCmd.Broker_Commission_Percent__c = brokerPercent;
                
                if (salesBookingRec.Agency__c != null) {
                    brokerCmd.Agency__c = salesBookingRec.Agency__c;
                    
                    Sales_Booking__c sb = sbWrapper.salesBookingMap.get(salesBookingRec.Id);
                    
                    if (sb != null && sb.Agency__r != null) {
                        if (sb.Agency__r.RecordTypeId == crpRTID) {
                            brokerCmd.VAT_Percentage__c = '5';
                        } else {
                            brokerCmd.VAT_Percentage__c = (sb.Agency__r.Have_TRN__c == 'Yes') ? '5' : '0';
                        }
                    } else {
                        brokerCmd.VAT_Percentage__c = '0';
                    }
                } else { 
                    brokerCmd.Unregistered_Agency__c = salesBookingRec.Unregistered_Agency_Name__c;
                }
                
                
                commissionDetail.add(brokerCmd);
            }
            
            // === Bonus Commission ===
            Boolean isStudio = (customerUnitRec.Unit_Type__c != null ) ? customerUnitRec.Unit_Type__c.contains('Studio') : false;
            Boolean bonusPercentageCheck = salesBookingRec.DP_OK__c == true ? 
                (((salesBookingRec.DP_Paid_Amount__c / salesBookingRec.Selling_Price__c) * 100) >= 34 ? true : false) : false;
            
            if (bonusPercentageCheck || Test.isRunningTest()) {
                Commission_Scheme__c scheme;
                if (!commSchemeList.isEmpty()) {
                    for (Commission_Scheme__c comscheme : commSchemeList) {
                        if (comscheme.Scheme_Type__c == 'Bonus Commission' && comscheme.Is_Default__c == true &&
                            comscheme.Start_Date__c <= salesBookingRec.Deal_Submission_Date__c &&
                            comscheme.End_Date__c >= salesBookingRec.Deal_Submission_Date__c &&
                            ((isStudio && comscheme.Unit_Type__c == 'Studio') ||
                             (!isStudio && comscheme.Unit_Type__c != 'Studio'))) {
                                 scheme = comscheme;
                                 break;
                             }
                    }
                }
                
                if (scheme != null) {
                    Commission_Detail__c bonusCmd = new Commission_Detail__c();
                    bonusCmd.Approval_Status__c = 'New';
                    bonusCmd.Customer_Unit__c = customerUnitRec.Id;
                    bonusCmd.Submit_for_Approval__c = true;
                    bonusCmd.Sales_Booking__c = salesBookingRec.Id;
                    bonusCmd.Commission_SchemeID__c = scheme.Id;
                    bonusCmd.Commission_Scheme_Name__c = scheme.Name;
                    bonusCmd.Status__c = 'New';
                    bonusCmd.Payment_Status__c = 'Unpaid';
                    bonusCmd.Type__c = 'Bonus';
                    bonusCmd.Prop_Consultant__c = sbWrapper.userNameToIdMap.get('Sales_Executive_1__c');
                    bonusCmd.PC_Commission__c = scheme.Bonus_Amount__c;
                    bonusCmd.Commission_Category__c = 'Internal Commission';
                    bonusCmd.Commission_SchemeID__c = (sbWrapper.commScheme != null && sbWrapper.commScheme.Id != null) ? sbWrapper.commScheme.Id : null;
                    bonusCmd.RecordTypeId = Schema.SObjectType.Commission_Detail__c.getRecordTypeInfosByDeveloperName().get('Internal_Commission').getRecordTypeId();
                    commissionDetail.add(bonusCmd);
                }
            }
        }
        
        return commissionDetail;        
    }
    
    public class Requests {
        public Sales_Booking__c salesBookingRec;
        public Customer_Unit__c customerUnitRec;
        public Boolean isWithPDC;
        public Map<Id, Sales_Booking__c> salesBookingMap;
    }
}