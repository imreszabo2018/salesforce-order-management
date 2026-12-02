@IsTest
private class OrderProductControllerTest {

    @TestSetup
    static void setupTestData() {
        Account account = new Account(
                Name = 'Test Account'
        );
        insert account;

        Id standardPricebookId = Test.getStandardPricebookId();

        Pricebook2 standardPricebook = new Pricebook2(
                Id = standardPricebookId,
                IsActive = true
        );
        update standardPricebook;

        Product2 product = new Product2(
                Name = 'Test Product',
                ProductCode = 'TEST-001',
                IsActive = true
        );
        insert product;

        PricebookEntry entry = new PricebookEntry(
                Pricebook2Id = standardPricebookId,
                Product2Id = product.Id,
                UnitPrice = 100,
                IsActive = true
        );
        insert entry;

        Order orderRecord = new Order(
                AccountId = account.Id,
                EffectiveDate = Date.today(),
                Status = 'Draft',
                Pricebook2Id = standardPricebookId
        );
        insert orderRecord;
    }

    private static Order getTestOrder() {
        return [
                SELECT Id, AccountId, Pricebook2Id, Status
                FROM Order
                LIMIT 1
        ];
    }

    private static PricebookEntry getTestPricebookEntry() {
        return [
                SELECT Id, UnitPrice
                FROM PricebookEntry
                WHERE Product2.ProductCode = 'TEST-001'
                LIMIT 1
        ];
    }

    @IsTest
    static void testGetAvailableProducts() {
        Order orderRecord = getTestOrder();

        Test.startTest();
        List<OrderProductController.ProductOption> results =
                OrderProductController.getAvailableProducts(
                        orderRecord.Id,
                        'Test Product',
                        10,
                        0
                );
        Test.stopTest();

        System.assertEquals(1, results.size());
        System.assertEquals('Test Product', results[0].productName);
        System.assertEquals(100, results[0].unitPrice);
    }

    @IsTest
    static void testGetOrderItems() {
        Order orderRecord = getTestOrder();

        Test.startTest();
        List<OrderProductController.OrderItemSummary> results =
                OrderProductController.getOrderItems(orderRecord.Id);
        Test.stopTest();

        System.assertEquals(0, results.size());
    }

    @IsTest
    static void testAddNewProduct() {
        Order orderRecord = getTestOrder();
        PricebookEntry entry = getTestPricebookEntry();

        Test.startTest();
        OrderProductController.OrderItemSummary result =
                OrderProductController.addProduct(
                        orderRecord.Id,
                        entry.Id
                );
        Test.stopTest();

        System.assertNotEquals(null, result.id);
        System.assertEquals('Test Product', result.productName);
        System.assertEquals(1, result.quantity);
        System.assertEquals(100, result.unitPrice);
        System.assertEquals(100, result.totalPrice);
    }

    @IsTest
    static void testIncreaseExistingProductQuantity() {
        Order orderRecord = getTestOrder();
        PricebookEntry entry = getTestPricebookEntry();

        Test.startTest();

        OrderProductController.addProduct(
                orderRecord.Id,
                entry.Id
        );

        OrderProductController.OrderItemSummary result =
                OrderProductController.addProduct(
                        orderRecord.Id,
                        entry.Id
                );

        Test.stopTest();

        System.assertEquals(2, result.quantity);
        System.assertEquals(200, result.totalPrice);
    }

    @IsTest
    static void testActivatedOrderCannotAddProduct() {
        Order orderRecord = getTestOrder();
        PricebookEntry entry = getTestPricebookEntry();

        OrderProductController.addProduct(
                orderRecord.Id,
                entry.Id
        );

        orderRecord.Status = 'Activated';
        update orderRecord;

        Test.startTest();

        Boolean exceptionThrown = false;

        try {
            OrderProductController.addProduct(
                    orderRecord.Id,
                    entry.Id
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(
                true,
                exceptionThrown,
                'Adding products to an activated Order should fail.'
        );
    }

    @IsTest
    static void testMissingParameters() {
        Test.startTest();

        Boolean exceptionThrown = false;

        try {
            OrderProductController.addProduct(null, null);
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }

        System.assertEquals(true, exceptionThrown);

        exceptionThrown = false;

        try {
            OrderProductController.getAvailableProducts(
                    null,
                    null,
                    null,
                    null
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }

    @IsTest
    static void testOrderWithoutPricebook() {
        Account account = [
                SELECT Id
                FROM Account
                LIMIT 1
        ];

        Order orderWithoutPricebook = new Order(
                AccountId = account.Id,
                EffectiveDate = Date.today(),
                Status = 'Draft'
        );
        insert orderWithoutPricebook;

        Test.startTest();

        Boolean exceptionThrown = false;

        try {
            OrderProductController.getAvailableProducts(
                    orderWithoutPricebook.Id,
                    null,
                    10,
                    0
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }
}