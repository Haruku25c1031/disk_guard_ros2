# SPDX-FileCopyrightText: 2026 Haruki Kanno
# SPDX-License-Identifier: BSD-3-Clause

from setuptools import find_packages, setup

package_name = 'disk_guard'

setup(
    name=package_name,
    version='0.1.0',
    packages=find_packages(exclude=['test']),
    data_files=[
        ('share/ament_index/resource_index/packages', ['resource/' + package_name]),
        ('share/' + package_name, ['package.xml']),
    ],
    install_requires=['setuptools'],
    zip_safe=True,
    maintainer='Haruki Kanno',
    maintainer_email='Haruku25c1031@users.noreply.github.com',
    description='Publish disk usage percentage and provide status and strict-mode services.',
    license='BSD-3-Clause',
    tests_require=['pytest'],
    entry_points={
        'console_scripts': [
            'disk_guard_node = disk_guard.disk_guard_node:main',
        ],
    },
)
