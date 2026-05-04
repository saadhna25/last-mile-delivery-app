const Driver = require('../models/Driver');
const Location = require('../models/Location');
const Order = require('../models/Order');

/**
 * PATCH /api/drivers/location — update driver location (called every 5 seconds)
 */
exports.updateLocation = async (req, res, next) => {
  try {
    const { lat, lng, orderId } = req.body;

    if (lat === undefined || lng === undefined) {
      return res.status(400).json({ success: false, message: 'lat and lng required' });
    }

    const driver = await Driver.findOneAndUpdate(
      { userId: req.user._id },
      {
        currentLocation: { lat, lng },
        lastUpdatedAt: new Date(),
      },
      { new: true }
    );

    if (!driver) {
      return res.status(404).json({ success: false, message: 'Driver profile not found' });
    }

    // Log to LOCATIONS collection if there's an active order
    if (orderId) {
      const activeOrder = await Order.findOne({
        _id: orderId,
        driverId: driver._id,
        status: { $in: ['assigned', 'pickedUp', 'inTransit'] },
      });

      if (activeOrder) {
        await Location.create({
          orderId,
          driverId: driver._id,
          coordinates: { lat, lng },
          recordedAt: new Date(),
        });
      }
    }

    res.status(200).json({
      success: true,
      message: 'Location updated',
      location: { lat, lng },
    });
  } catch (error) {
    next(error);
  }
};

/**
 * PATCH /api/drivers/availability — toggle availability
 */
exports.toggleAvailability = async (req, res, next) => {
  try {
    const { isAvailable } = req.body;

    const driver = await Driver.findOneAndUpdate(
      { userId: req.user._id },
      { isAvailable },
      { new: true }
    );

    if (!driver) {
      return res.status(404).json({ success: false, message: 'Driver profile not found' });
    }

    res.status(200).json({
      success: true,
      message: `You are now ${isAvailable ? 'available' : 'unavailable'} for deliveries`,
      driver,
    });
  } catch (error) {
    next(error);
  }
};

/**
 * GET /api/drivers/profile — get driver's own profile
 */
exports.getProfile = async (req, res, next) => {
  try {
    const driver = await Driver.findOne({ userId: req.user._id }).populate(
      'userId',
      'name phone'
    );

    if (!driver) {
      return res.status(404).json({ success: false, message: 'Driver profile not found' });
    }

    res.status(200).json({ success: true, driver });
  } catch (error) {
    next(error);
  }
};

/**
 * GET /api/drivers/active-order — get driver's currently active order
 */
exports.getActiveOrder = async (req, res, next) => {
  try {
    const driver = await Driver.findOne({ userId: req.user._id });
    if (!driver) {
      return res.status(404).json({ success: false, message: 'Driver profile not found' });
    }

    const activeOrder = await Order.findOne({
      driverId: driver._id,
      status: { $in: ['assigned', 'pickedUp', 'inTransit'] },
    }).populate('customerId', 'name phone');

    res.status(200).json({ success: true, order: activeOrder });
  } catch (error) {
    next(error);
  }
};
