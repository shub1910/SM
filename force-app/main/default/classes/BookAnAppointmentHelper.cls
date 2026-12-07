public without sharing class BookAnAppointmentHelper {

    @AuraEnabled
    public static Map<String, Object> getInitValues(Id recordId){
        try {
            Map<String, Object> returnMap = new Map<String, Object>();
            returnMap.put('hasBooking', false);
            returnMap.put('recordTypeId', getAppointmentRecordTypeId());
            List<Calling_List__c> bookedAppointments = [SELECT Id, Name FROM Calling_List__c WHERE Case__c = :recordId AND RecordType.DeveloperName = 'Appointment_List' AND Appointment_Status__c IN('Requested','Confirmed')];

            if(!bookedAppointments.isEmpty()){
                returnMap.put('bookedAppointments', bookedAppointments);                returnMap.put('hasBooking', true);
            }

            return returnMap;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    /*  Added by    : Rahul Salunke
        Date        : 26/7/24
        Desc        : fetching appointmentList record type id 
    */
    public static string viewingExecutive;
    @AuraEnabled
    public static Id getAppointmentRecordTypeId(){
        try {
            lIST<RecordType> recordTypeList = [SELECT Id,DeveloperName,SobjectType  FROM RecordType WHERE  DeveloperName = 'Appointment_List'];
            return (recordTypeList.size() > 0) ? recordTypeList[0].Id : null;
        } catch (Exception e) {            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static Map<String,Object> fetchSlots(Date dateOfAppointment, String buildingName ,string projectName, String subProcess) {
        try {
            Map<String,Object> result = new Map<String,Object>();
            Datetime dt = DateTime.newInstance(dateOfAppointment, Time.newInstance(0, 0, 0, 0));
            String dayOfWeek = dt.format('EEEE');
            System.debug('Day : ' + dayOfWeek);
            System.debug('dateOfAppointment ==> ' + dateOfAppointment + ' buildingName ==> ' + buildingName + ' projectName ==> ' + projectName);
            Id queueId = [SELECT Id,Name FROM Group WHERE Name = 'Service Appointment Queue' AND Type = 'Queue' LIMIT 1]?.Id;
            viewingExecutive = (queueId != null) ? [SELECT Id,Name FROM Group where id =: queueId].Name : null;
            List<AppointementDetails> appointmentDetailList = new List<AppointementDetails>();
            Map<String, Decimal> appointmentCount = new Map<String, Decimal>();
            List<Appointment__c> appointments = [
                SELECT Id, Name, Building__c, Owner.Name, No_Of_Slot__c, Slots__c, Booked__c, Remaining__c, Process_Name__c, Sub_Process__c, User__c, User__r.Name, Start_Date__c, End_Date__c,
                        (
                            SELECT Id, Name,RecordType.DeveloperName,Purpose__c, Sub_Purpose__c,Time_Slot__c, Date_for_Appointment__c
                            FROM Calling_Lists__r
                            WHERE Date_for_Appointment__c =:dateOfAppointment AND RecordType.DeveloperName = 'Appointment_List' AND Appointment_Status__c IN('Requested','Confirmed','Completed')
                        )
                FROM Appointment__c
                WHERE Start_Date__c <=:dateOfAppointment AND End_Date__c >=: dateOfAppointment AND Sub_Process__c =: subProcess
                ORDER BY Name, Slots__c, Start_Date__c
            ];
            for(Appointment__c appointment : appointments) {
                if(appointment.Building__c != null){
                    appointmentCount.put(generateKey(appointment, dateOfAppointment), appointment.No_Of_Slot__c);

                    for(Calling_List__c callinglist : appointment.Calling_Lists__r) {
                        String key = generateKey(appointment, callinglist.Date_for_Appointment__c);
                        if(appointmentCount.containsKey(key)){                            Decimal count = appointmentCount.get(key);                            appointmentCount.put(key, count - 1);
                        }
                    }
                }
            }
            Map<Id, Decimal> appointmentToRmainingSlotCount = new Map<Id, Decimal>();
            for(Appointment__c appointment : appointments) {
                if(appointment.Building__c != null){
                    // commenting this condition as we don't need to compare with building and project "&& buildingName.equals(appointment.Building__c)"
                    String key = generateKey(appointment, dateOfAppointment);
                    if(appointmentCount.get(key) != null && appointmentCount.get(key) >= 0){
                        appointmentDetailList.add(new AppointementDetails(appointment, queueId));                        appointmentToRmainingSlotCount.put(appointment.Id, appointmentCount.get(key));
                    }
                }
            }

            result.put('appointmentDetailList', appointmentDetailList);
            result.put('appointmentCount', appointmentToRmainingSlotCount);
            return result;
        } catch (Exception ex) {           throw new AuraHandledException(ex.getMessage());
        } 
    }

    private static String generateKey(Appointment__c appointment, Date dateOfAppointment) {
        String appointmentKey = '';
        if (dateOfAppointment != null) {            appointmentKey = dateOfAppointment.year()+'-'+dateOfAppointment.month()+'-'+dateOfAppointment.day()+':'+appointment.Id;
        }else{            appointmentKey = dateOfAppointment.year()+'-'+dateOfAppointment.month()+'-'+dateOfAppointment.day()+':'+appointment.Id;
        }        return appointmentKey;
    }


    @AuraEnabled
    public static string validaterequest(string UnitId){  
        List<Calling_List__c>  serviceAppointment = [SELECT Id FROM Calling_List__c where Customer_Unit__c =:UnitId AND Appointment_Status__c IN ('Requested','Confirmed') ];
        if(!serviceAppointment.isEmpty()) return 'Yes';
        else return 'No';
    }

    @AuraEnabled
    public static void updatecustomerUnit(string recordId ,string dateofappoitnment,string slots){
        Customer_Unit__c updateUnit = new Customer_Unit__c();
        updateUnit.id = recordId;
        //updateUnit.Appointment_Allowed_From__c = Date.parse(dateofappoitnment);
        UPDATE updateUnit;
    }
    /*  Added by    : Rahul Salunke
        Date        : 15/1/25
        Desc        : to create event record for calling list
    */
    @AuraEnabled
    public static Event createEventRecord(String callingListId) {
        try {
            // Fetch the Calling_List__c record
            Calling_List__c callingList = [
                SELECT Id, Purpose__c, Sub_Purpose__c, Time_Slot__c, Owner.Name, Owner.Email, OwnerId, Date_for_Appointment__c
                FROM Calling_List__c
                WHERE Id = :callingListId
            ];
    
            // Extract the date and time slot
            Date availableDate = callingList.Date_for_Appointment__c; 
            String timeSlot = callingList.Time_Slot__c;
    
            if (String.isEmpty(timeSlot) || availableDate == null) {
                throw new AuraHandledException('Time slot or available date is missing.');
            }
    
            // Split the time slot into start and end times
            String[] timeParts = timeSlot.split('-');
            if (timeParts.size() != 2) {
                throw new AuraHandledException('Invalid time slot format. Expected format: HH:mm-HH:mm');
            }
    
            String startTime = timeParts[0].trim(); // Start time in HH:mm
            String endTime = timeParts[1].trim();   // End time in HH:mm
    
            // Convert the Date to String in yyyy-MM-dd format with proper zero-padding
            String availableDateStr = availableDate.year() + '-' + 
                                      (availableDate.month() < 10 ? '0' + String.valueOf(availableDate.month()) : String.valueOf(availableDate.month())) + '-' + 
                                      (availableDate.day() < 10 ? '0' + String.valueOf(availableDate.day()) : String.valueOf(availableDate.day()));
    
            // Create startDateTime and endDateTime using Datetime.valueOfGmt
            Datetime startDateTime = Datetime.valueOfGmt(availableDateStr + ' ' + startTime + ':00');
            Datetime endDateTime = Datetime.valueOfGmt(availableDateStr + ' ' + endTime + ':00');
    
            // Calculate the duration in minutes
            Long durationMinutes = (endDateTime.getTime() - startDateTime.getTime()) / (1000 * 60);
    
            // Create the Event record
            Event evn = new Event();
            evn.OwnerId = callingList.OwnerId;
            evn.ActivityDate = availableDate;
            evn.DurationInMinutes = (Integer) durationMinutes;
            evn.StartDateTime = startDateTime;
            evn.EndDateTime = endDateTime;
            evn.WhatId = callingList.Id;
            evn.IsReminderSet = true;
            evn.Subject = 'Meeting';
            evn.ActivityDateTime = startDateTime;
            evn.Type = 'Meeting';
    
            // Insert the Event record
            INSERT evn;
    
            return evn;
    
        } catch (Exception e) {
            // Handle any errors and throw an AuraHandledException
            throw new AuraHandledException('Error creating event record: ' + e.getMessage());
        }
    }
    






    /*  Added by    : Rahul Salunke
        Date        : 13/1/25
        Desc        : fetching record details from sobject type
    */
    @AuraEnabled(cacheable=true)
    public static sObjectDetailsWrapper getRelatedRecordDetails(Id sObjectId) {
        try {
            sObjectDetailsWrapper wrapper = new sObjectDetailsWrapper();
            
            String sObjectType = sObjectId.getSObjectType().getDescribe().getName();

            if (sObjectType == 'Calling_List__c') {
                wrapper.sobjectRecord = [SELECT Id, Name, Customer_Unit__c, Customer_Unit__r.Account__c, Customer_Unit__r.Building__r.Id,
                                    Customer_Unit__r.Project__r.Appointment_Days__c, Customer_Unit__r.Project__r.Appointment_Date__c,
                                    Customer_Unit__r.Project__r.Name, Customer_Unit__r.Appointment_Allowed_From__c
                                    FROM Calling_List__c
                                    WHERE Id = :sObjectId LIMIT 1];
                wrapper.sobjectName = 'Calling_List__c';
                                    
            } else if (sObjectType == 'Case') {
                wrapper.sobjectRecord = [SELECT Id, Existing_Customer_Unit__c , Existing_Customer_Unit__r.Account__c, Existing_Customer_Unit__r.Building__r.Id,
                                    Existing_Customer_Unit__r.Project__r.Appointment_Days__c, Existing_Customer_Unit__r.Project__r.Appointment_Date__c,
                                    Existing_Customer_Unit__r.Project__r.Name, Existing_Customer_Unit__r.Appointment_Allowed_From__c
                                    FROM Case
                                    WHERE Id = :sObjectId LIMIT 1];
                wrapper.sobjectName = 'Case';
            } else {
                throw new AuraHandledException('Unsupported SObject type: ' + sObjectType);
            }
            return wrapper;
        } catch (Exception e) {
            System.debug('Error in getRelatedRecordDetails: ' + e.getMessage());
            throw new AuraHandledException('An error occurred while fetching the record details. Please try again.');
        }
    }

    public class sObjectDetailsWrapper{
        @AuraEnabled public SObject sobjectRecord;
        @AuraEnabled public String sobjectName;
    }
    public class AppointementDetails{
        @AuraEnabled public String appointmentId;
        @AuraEnabled public String appointmentName;
        @AuraEnabled public String processName;
        @AuraEnabled public String slots;
        @AuraEnabled public String userName;
        @AuraEnabled public String userId;
        @AuraEnabled public Decimal remaining;
        @AuraEnabled public String subProcess;
        @AuraEnabled public String buildings;
        @AuraEnabled public String ownerName;
        @AuraEnabled public Id ownerId;
        @AuraEnabled public Date startDate;
        @AuraEnabled public Date endDate;
        @AuraEnabled public Boolean isHavingServiceAgreement;
        @AuraEnabled public String classToApply;
        @AuraEnabled public String bookedAppointment;
        @AuraEnabled public String viewingExecutiveName;
        @AuraEnabled public List<Calling_List__c> listOfCallingList;
        @AuraEnabled public Boolean isCallingListAvailable;
        public String customerUnit;
        public String parentRecordId;
        public Date appointmentDate;
        public Boolean bookedFromPortal;

        public AppointementDetails(Appointment__c appointment, Id queueId){
            this.remaining = appointment.Remaining__c != null && appointment.Remaining__c >= 0 ? appointment.Remaining__c : 0;
            this.userName = appointment.User__c != null ? appointment.User__r.Name : '';
            this.userId = appointment.User__c;
            this.appointmentId = appointment.Id;
            this.appointmentName = appointment.Name;
            this.processName = appointment.Process_Name__c;
            this.slots = appointment.Slots__c;
            this.subProcess = appointment.Sub_Process__c;
            this.buildings = appointment.Building__c;
            this.ownerName = appointment.Owner.Name;
            this.startDate = appointment.Start_Date__c;
            this.endDate = appointment.End_Date__c;
            this.listOfCallingList = !appointment.Calling_Lists__r.isEmpty() ? appointment.Calling_Lists__r : null;
            this.isHavingServiceAgreement = !appointment.Calling_Lists__r.isEmpty();
            integer countofAppointment = appointment.Calling_Lists__r.size() ;
            this.isCallingListAvailable = !appointment.Calling_Lists__r.isEmpty() && appointment.Calling_Lists__r.size() > 0 ? true : false;

            if(!appointment.Calling_Lists__r.isEmpty() && countofAppointment >= appointment.No_Of_Slot__c) this.isHavingServiceAgreement = true;
            else this.isHavingServiceAgreement = false;
            if(this.isHavingServiceAgreement)
            this.bookedAppointment = appointment.Calling_Lists__r[0].Name;
            this.classToApply = this.isHavingServiceAgreement ? 'greyOut' : 'normal';
            this.ownerId = appointment.User__c != null ? appointment.User__c : queueId;
            this.viewingExecutiveName = appointment.User__c != null ? appointment.User__r.Name : (viewingExecutive != null) ? viewingExecutive : '';
        }
    }

}