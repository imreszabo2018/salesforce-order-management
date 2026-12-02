public with sharing class OrderConfirmationService {

    private static final String ENDPOINT =
            'https://salesforce-orders-imre.requestcatcher.com/test';

    @AuraEnabled
    public static void sendConfirmation(Id orderId) {

        Order orderRecord = [
                SELECT Id, OrderNumber, Type, Status, Account.AccountNumber
                FROM Order
                WHERE Id = :orderId
                LIMIT 1
        ];

        if (orderRecord.Status == 'Activated') {
            throw new AuraHandledException(
                    'This order has already been activated and cannot be confirmed again.'
            );
        }

        List<OrderItem> orderItems = [
                SELECT Id, Quantity, UnitPrice,
                        Activation_Status__c,
                        PricebookEntry.Product2.Name,
                        PricebookEntry.Product2.ProductCode
                FROM OrderItem
                WHERE OrderId = :orderId
        ];

        List<Map<String, Object>> products = new List<Map<String, Object>>();

        for (OrderItem item : orderItems) {
            products.add(new Map<String, Object>{
                    'name' => item.PricebookEntry.Product2.Name,
                    'code' => item.PricebookEntry.Product2.ProductCode,
                    'unitPrice' => item.UnitPrice,
                    'quantity' => item.Quantity
            });
        }

        Map<String, Object> payload = new Map<String, Object>{
                'accountNumber' => orderRecord.Account.AccountNumber,
                'orderNumber' => orderRecord.OrderNumber,
                'type' => orderRecord.Type,
                'status' => orderRecord.Status,
                'orderProducts' => products
        };

        HttpRequest request = new HttpRequest();
        request.setEndpoint(ENDPOINT);
        request.setMethod('POST');
        request.setHeader('Content-Type', 'application/json');
        request.setTimeout(120000);
        request.setBody(JSON.serialize(payload));

        Http http = new Http();
        HttpResponse response;

        try {
            response = http.send(request);
        } catch (CalloutException e) {
            throw new AuraHandledException(
                    'Order confirmation request failed: ' + e.getMessage()
            );
        }

        if (response.getStatusCode() != 200) {
            throw new CalloutException(
                    'Order confirmation failed. HTTP status: ' +
                            response.getStatusCode()
            );
        }

        List<OrderItem> itemsToUpdate = new List<OrderItem>();

        for (OrderItem item : orderItems) {
            itemsToUpdate.add(new OrderItem(
                    Id = item.Id,
                    Activation_Status__c = 'Activated'
            ));
        }

        Database.SaveResult[] results = Database.update(itemsToUpdate, false);

        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                for (Database.Error err : result.getErrors()) {
                    throw new AuraHandledException(
                            'OrderItem update error: ' +
                                    err.getStatusCode() + ' - ' +
                                    err.getMessage() +
                                    ' Fields: ' + String.join(err.getFields(), ', ')
                    );
                }
            }
        }

        orderRecord.Status = 'Activated';
        update orderRecord;
    }
}