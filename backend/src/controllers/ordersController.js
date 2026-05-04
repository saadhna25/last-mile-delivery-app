const { validationResult } = require('express-validator');
const Order = require('../models/Order');
const Driver = require('../models/Driver');
const Location = require('../models/Location');
const OrderHistory = require('../models/OrderHistory');
const { calculateETA } = require('../services/mapsService');

/**
 * POST /api/orders — customer creates order
 */
exports.createOrder = async (req, res, next) => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({ success: false, errors: errors.array() });
    }

    const {
      pickupAddress,
      dropoffAddress,
      itemDescription,
      receiverName,
      receiverContact,
    } = req.body;

    const order = await Order.create({
      customerId: req.user._id,
      pickupAddress,
      dropoffAddress,
      itemDescription,
      receiverName,
      receiverContact,
      statusHistory: [{ status: 'pending', note: 'Order placed by customer' }],
    });

    res.status(201).json({
      success: true,
      message: 'Order placed successfully',
      order,
    });
  } catch (error) {
    next(error);
  }
};

/**
 * GET /api/orders — get orders (customer: their own | driver: available)
 */
exports.getOrders = async (req, res, next) => {
  try {
    let query = {};

    if (req.user.role === 'customer') {
      query.customerId = req.user._id;
    } else if (req.user.role === 'driver') {
      const driver = await Driver.findOne({ userId: req.user._id });
      if (!driver) {
        return res.status(404).json({ success: false, message: 'Driver profile not found' });
      }
      // Show available pending orders + orders assigned to this driver
      query = {
        $or: [
          { status: 'pending' },
          { driverId: driver._id },
        ],
      };
    }

    const orders = await Order.find(query)
      .sort({ createdAt: -1 })
      .populate('customerId', 'name phone')
      .populate('driverId', 'userId currentLocation');

    res.status(200).json({ success: true, count: orders.length, orders });
  } catch (error) {
    next(error);
  }
};

/**
 * GET /api/orders/:id — get single order
 */
exports.getOrder = async (req, res, next) => {
  try {
    const order = await Order.findById(req.params.id)
      .populate('customerId', 'name phone')
      .populate({
        path: 'driverId',
        populate: { path: 'userId', select: 'name phone' },
      });

    if (!order) {
      return res.status(404).json({ success: false, message: 'Order not found' });
    }

    // Security: only owner or assigned driver can view
    const isOwner = order.customerId._id.toString() === req.user._id.toString();
    let isAssignedDriver = false;

    if (req.user.role === 'driver' && order.driverId) {
      const driver = await Driver.findOne({ userId: req.user._id });
      isAssignedDriver = driver?._id.toString() === order.driverId._id?.toString();
    }

    if (!isOwner && !isAssignedDriver) {
      return res.status(403).json({ success: false, message: 'Access denied' });
    }

    res.status(200).json({ success: true, order });
  } catch (error) {
    next(error);
  }
};

/**
 * PATCH /api/orders/:id/status — driver updates delivery status
 */
exports.updateOrderStatus = async (req, res, next) => {
  try {
    const { status } = req.body;
    const driver = await Driver.findOne({ userId: req.user._id });

    if (!driver) {
      return res.status(404).json({ success: false, message: 'Driver profile not found' });
    }

    const order = await Order.findById(req.params.id);
    if (!order) {
      return res.status(404).json({ success: false, message: 'Order not found' });
    }

    // Handle "assigned" status — driver accepting a pending order
    if (status === 'assigned') {
      if (order.status !== 'pending') {
        return res.status(400).json({ success: false, message: 'Order is no longer available' });
      }
      if (!driver.canAcceptOrders()) {
        return res.status(403).json({ success: false, message: 'Driver is not active or unavailable' });
      }

      order.driverId = driver._id;
      order.transitionTo('assigned', 'Driver accepted the mission');
      driver.isAvailable = false;
      await driver.save();
    } else {
      // For all other transitions, verify this driver owns the order
      if (order.driverId?.toString() !== driver._id.toString()) {
        return res.status(403).json({ success: false, message: 'Not your order' });
      }

      order.transitionTo(status, `Driver marked as ${status}`);

      // ETA calculation on pickedUp
      if (status === 'pickedUp') {
        try {
          const eta = await calculateETA(
            order.pickupAddress,
            order.dropoffAddress
          );
          order.etaMinutes = eta.etaMinutes;
          order.etaCalculatedAt = new Date();
        } catch (etaError) {
          console.error('ETA calculation failed:', etaError);
        }
      }

      // On delivered: log to history, free up driver
      if (status === 'delivered') {
        await OrderHistory.create({
          orderId: order._id,
          customerId: order.customerId,
          driverId: order.driverId,
          etaGiven: order.etaMinutes,
          actualDeliveryTime: new Date(),
          receiverName: order.receiverName,
          pickupAddress: {
            formattedAddress: order.pickupAddress.formattedAddress,
            lat: order.pickupAddress.lat,
            lng: order.pickupAddress.lng,
          },
          dropoffAddress: {
            formattedAddress: order.dropoffAddress.formattedAddress,
            lat: order.dropoffAddress.lat,
            lng: order.dropoffAddress.lng,
          },
          itemDescription: order.itemDescription,
          completedAt: new Date(),
        });

        driver.completedMissions.push({
          orderId: order._id,
          completedAt: new Date(),
          etaGiven: order.etaMinutes,
        });
        driver.isAvailable = true;
        await driver.save();
      }
    }

    await order.save();

    res.status(200).json({
      success: true,
      message: `Order status updated to ${status}`,
      order,
    });
  } catch (error) {
    if (error.message?.includes('Invalid status transition')) {
      return res.status(400).json({ success: false, message: error.message });
    }
    next(error);
  }
};

/**
 * GET /api/orders/:id/location — get latest driver location for an order
 */
exports.getOrderLocation = async (req, res, next) => {
  try {
    const order = await Order.findById(req.params.id);
    if (!order) {
      return res.status(404).json({ success: false, message: 'Order not found' });
    }

    // Only order owner can view location
    if (order.customerId.toString() !== req.user._id.toString()) {
      if (req.user.role !== 'driver') {
        return res.status(403).json({ success: false, message: 'Access denied' });
      }
    }

    const latestLocation = await Location.findOne({ orderId: req.params.id })
      .sort({ recordedAt: -1 });

    if (!latestLocation) {
      return res.status(404).json({ success: false, message: 'No location data yet' });
    }

    res.status(200).json({ success: true, location: latestLocation });
  } catch (error) {
    next(error);
  }
};

/**
 * GET /api/orders/history — order history
 */
exports.getOrderHistory = async (req, res, next) => {
  try {
    let query = {};

    if (req.user.role === 'customer') {
      query.customerId = req.user._id;
    } else if (req.user.role === 'driver') {
      const driver = await Driver.findOne({ userId: req.user._id });
      if (!driver) {
        return res.status(404).json({ success: false, message: 'Driver profile not found' });
      }
      query.driverId = driver._id;
    }

    const history = await OrderHistory.find(query)
      .sort({ completedAt: -1 })
      .limit(50);

    res.status(200).json({ success: true, count: history.length, history });
  } catch (error) {
    next(error);
  }
};
