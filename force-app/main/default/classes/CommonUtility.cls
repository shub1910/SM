public without sharing class CommonUtility {

    public static String[] to_19 = new string[]{ 'zero', 'one',  'two', 'three', 'four',  'five',  'six',  
            'seven', 'eight', 'nine', 'ten',  'eleven', 'twelve', 'thirteen',  
           'fourteen', 'fifteen', 'sixteen', 'seventeen', 'eighteen', 'nineteen' };
    public static String[] tens = new string[]{ 'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy', 'eighty', 'ninety'};
    public static String[] denom = new string[]{ '',  
        'thousand',   'million',     'billion',    'trillion',    'quadrillion',  
        'quintillion', 's!xtillion',   'septillion',  'octillion',   'nonillion',  
        'decillion',  'undecillion',   'duodecillion', 'tredecillion',  'quattuordecillion',  
        's!xdecillion', 'septendecillion', 'octodecillion', 'novemdecillion', 'vigintillion' };
    
    //Convert amount into words
    public static String convertAmountIntoWords(Decimal val, String countryOrCurrency){
        String amountInWords = '';
        String strVal = String.ValueOf(val); // Convert Number to string
        String NumberToString1;
        String NumberToString2;
        String integerPart =strVal;
        String decimalPart;
        if(strVal.contains('.')){
            integerPart =strVal.substringBefore('.');
            decimalPart =strVal.substringAfter('.');
        }
        
        NumberToString1 = english_number(long.valueof(integerPart));// Get Number to String of before decimal place.
        if(!String.isBlank(decimalPart) && decimalPart != null){
            NumberToString2 = english_number(long.valueof(decimalPart));// Get Number to String of after decimal place.
        }
        String primaryUnit;
        String secondaryUnit;
        List<Country_Currency_Mapping__c> countryCurrencyMatrix= [Select Id, Country__c,Currency__c,Primary_Unit__c,Secondary_Unit__c from Country_Currency_Mapping__c where Country__c =: countryOrCurrency OR Currency__c =:countryOrCurrency];
        if(countryCurrencyMatrix != null && !countryCurrencyMatrix.isEmpty()){
            primaryUnit = countryCurrencyMatrix[0].Primary_Unit__c;
            secondaryUnit = countryCurrencyMatrix[0].Secondary_Unit__c;
        }
        if(!String.isBlank(primaryUnit) && !String.isBlank(secondaryUnit)) {
            amountInWords = NumberToString1.toUppercase() + ' '+ primaryUnit.toUppercase() + ' '+ (NumberToString2 != null ? 'AND '+NumberToString2.toUppercase() +' '+secondaryUnit.toUppercase()+' ONLY' : 'AND ZERO '+secondaryUnit.toUppercase()+' ONLY');
    } else {
            amountInWords = NumberToString1.toUppercase() + ' '+ (NumberToString2 != null ? 'AND '+NumberToString2.toUppercase() +' ONLY' : 'AND ZERO ONLY') ;
        }
        return amountInWords;
    }

    public static String english_number(long val) {  
        if (val < 100) {  
            return convert_nn(val.intValue());  
        }  
        if (val < 1000) {  
            return convert_nnn(val.intValue());  
        } 
        //String[] denom = ConstantUtility.denom;
        for (integer v = 0; v < denom.size(); v++) {  
            integer didx = v - 1;  
            integer dval = (integer)Math.pow(1000, v);  
            if (dval > val) {  
                integer mod = (integer)Math.pow(1000, didx);  
                integer l = (integer) val / mod;  
                integer r = (integer) val - (l * mod);  
                String ret = convert_nnn(l) + ' ' + denom[didx];  
                if (r > 0) {  
                    ret += ' ' + english_number(r);  
                }  
                return ret;  
            }  
        }  
        return 'Should never get here, bottomed out in english_number';  
    }

    //Convert a value < 100 to English.    
    public static String convert_nn(integer val) {
        if (val < 20)  
            return to_19[val];  
        if(val == 100)  
            return 'One Hundred';  
        for (integer v = 0; v < tens.size(); v++) {  
            String dcap = tens[v];  
            integer dval = 20 + 10 * v;  
            if (dval + 10 > val) {  
                if (Math.Mod(val,10) != 0)  
                    return dcap + ' ' + to_19[Math.Mod(val,10)];  
                return dcap;  
            }      
        }  
        return 'Should never get here, less than 100 failure';  
    }  
    
    public static String convert_nnn(integer val) {  
        String word = '';  
        integer rem = val / 100;  
        integer mod = Math.mod(val,100);
        //String[] to_19 = ConstantUtility.to_19;
        if (rem > 0) {  
            word = to_19[rem] + ' hundred';  
            if (mod > 0) {  
                word += ' ';  
            }  
        }  
        if (mod > 0) {  
            word += convert_nn(mod);  
        }  
        return word;  
    }

    //get picklist field values
    public static Map<String, String> getPicklistLabelsAndValues(Schema.SObjectType sObjType, String fieldAPIName){
        Map<String, String> picklistValues = new Map<String, String>();
        Map<String,Schema.SObjectField> sObjectFields = sObjType.getDescribe().fields.getMap() ;
        Schema.DescribeFieldResult fieldDesResult = sObjectFields.get(fieldAPIName).getDescribe();
        for(Schema.PicklistEntry ple : fieldDesResult.getPicklistValues()){
            picklistValues.put(ple.getValue(), ple.getLabel());
        }
        return picklistValues;
    }
    
    //get picklist field value label from api value
    public static String getPicklistLabel(Schema.SObjectType sObjType, String fieldAPIName, String fieldAPIValue){
        String label = '';
        Schema.DescribeSObjectResult desResult = sObjType.getDescribe();
        Map<String,Schema.SObjectField> sObjectFields = desResult.fields.getMap() ;
        Schema.DescribeFieldResult fieldDesResult = sObjectFields.get(fieldAPIName).getDescribe();
        List<Schema.PicklistEntry> ple = fieldDesResult.getPicklistValues();
        for(Schema.PicklistEntry pval : ple){
            if(fieldAPIValue == pval.getValue()){
                label = pval.getLabel();
                break;
            }
        }
        return label;
    }
    
    public static string fetchCountryCodeValueStandard(String countryCode, String sObjectTypeName, String fieldAPIName){
        Schema.SObjectType leadType = Schema.getGlobalDescribe().get(sObjectTypeName);
        Map<String, String> picklistValues = CommonUtility.getPicklistLabelsAndValues(leadType, fieldAPIName);//'Mobile_Country_Code__c');
        String countryCodeValue = '';
        for(String picklist : picklistValues.values()){
            if(picklist.contains(countryCode)){
                countryCodeValue = picklist;
                break;
            }
        }
        return countryCodeValue;
    }
}