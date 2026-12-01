import { createElement } from '@lwc/engine-dom';
import OrderProducts from 'c/orderProducts';
import getOrderItems from '@salesforce/apex/OrderProductController.getOrderItems';
import { refreshApex } from '@salesforce/apex';
import { registerApexTestWireAdapter } from '@salesforce/sfdx-lwc-jest';

jest.mock('@salesforce/apex', () => ({
    refreshApex: jest.fn()
}), { virtual: true });

const getOrderItemsAdapter = registerApexTestWireAdapter(getOrderItems);

const flushPromises = () => new Promise(resolve => setTimeout(resolve, 0));

describe('c-order-products', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('displays order items when data is returned', async () => {
        const element = createElement('c-order-products', {
            is: OrderProducts
        });

        element.recordId = '801000000000001';
        document.body.appendChild(element);

        getOrderItemsAdapter.emit([
            {
                id: 'item1',
                productName: 'Test Product',
                unitPrice: 100,
                quantity: 2,
                totalPrice: 200
            }
        ]);

        await flushPromises();

        expect(element.shadowRoot.textContent).toContain('Test Product');
        expect(element.shadowRoot.textContent).toContain('Quantity');
        expect(element.shadowRoot.textContent).not.toContain(
            'No products have been added to this Order yet.'
        );
    });

    it('displays an empty message when no order items exist', async () => {
        const element = createElement('c-order-products', {
            is: OrderProducts
        });

        document.body.appendChild(element);

        getOrderItemsAdapter.emit([]);

        await flushPromises();

        expect(element.shadowRoot.textContent).toContain(
            'No products have been added to this Order yet.'
        );
    });

    it('displays an error message when loading fails', async () => {
        const element = createElement('c-order-products', {
            is: OrderProducts
        });

        document.body.appendChild(element);

        getOrderItemsAdapter.error({
            message: 'Unable to load order items'
        });

        await flushPromises();

        expect(element.shadowRoot.textContent).toContain(
            'Unable to load order items'
        );
    });

    it('refreshes order items when refresh is called', async () => {
        const element = createElement('c-order-products', {
            is: OrderProducts
        });

        document.body.appendChild(element);

        getOrderItemsAdapter.emit([]);

        await flushPromises();

        refreshApex.mockResolvedValue();

        await element.refresh();

        expect(refreshApex).toHaveBeenCalledTimes(1);
    });
});